-- แจ่วฮ้อน POS: ตั้งค่าฐานข้อมูล Supabase
-- วิธีใช้: Supabase → SQL Editor → New query → วางทั้งไฟล์นี้ → กด Run (รันครั้งเดียวพอ)
-- ทุกตารางเปิด Row Level Security: เฉพาะบัญชีที่ล็อกอินแล้ว (เครื่องร้าน + เจ้าของ) อ่านเขียนได้

-- วันขาย (เปิดร้าน / ปิดร้าน)
create table if not exists public.days (
  id          uuid primary key,              -- สร้างจากมือถือ ส่งซ้ำได้ไม่เกิดข้อมูลซ้ำ
  opened_at   timestamptz not null,
  float_baht  integer not null default 0,    -- เงินทอนตั้งต้น
  closed_at   timestamptz,
  counted     integer,                       -- เงินสดที่นับได้ตอนปิดร้าน
  expected    integer,                       -- เงินสดที่ควรมี
  diff        integer,                       -- เกิน (+) / ขาด (-)
  updated_at  timestamptz not null default now()
);

-- บิล (หนึ่งบิลอาจมีหลายชาม เก็บรายละเอียดชามใน lines)
create table if not exists public.orders (
  id           uuid primary key,             -- สร้างจากมือถือ
  day_id       uuid not null references public.days(id),
  bill_no      integer not null,             -- เลขบิล นับต่อทั้งวัน
  card         integer,                      -- เลขบัตรคิว (1–10 วนใช้)
  created_at   timestamptz not null,
  total        integer not null,             -- บาท
  pay          text not null check (pay in ('cash','qr')),
  received     integer not null,
  status       text not null check (status in ('waiting','served','void')),
  served_at    timestamptz,
  void_reason  text,
  lines        jsonb not null,               -- [{opt, qty, g:{neck,belly,liver}, price}]
  updated_at   timestamptz not null default now()
);
create index if not exists orders_day_idx on public.orders(day_id);

-- เงินที่จ่ายออกจากกระเป๋า (เช่น ซื้อน้ำแข็ง)
create table if not exists public.paid_outs (
  id          uuid primary key,
  day_id      uuid not null references public.days(id),
  amount      integer not null check (amount > 0),
  note        text not null,
  created_at  timestamptz not null
);

-- การตั้งค่าร้าน (ราคา กรัม ราคาเนื้อ บัตรคิว) แถวเดียว
create table if not exists public.settings (
  id          integer primary key default 1 check (id = 1),
  data        jsonb not null,
  updated_at  timestamptz not null default now()
);

-- อัปเดตเวลาแก้ไขล่าสุดให้อัตโนมัติ
create or replace function public.touch_updated_at() returns trigger
language plpgsql as $$ begin new.updated_at = now(); return new; end $$;
drop trigger if exists days_touch on public.days;
create trigger days_touch before update on public.days for each row execute function public.touch_updated_at();
drop trigger if exists orders_touch on public.orders;
create trigger orders_touch before update on public.orders for each row execute function public.touch_updated_at();
drop trigger if exists settings_touch on public.settings;
create trigger settings_touch before update on public.settings for each row execute function public.touch_updated_at();

-- สิทธิ์ระดับตาราง (โปรเจกต์ใหม่ของ Supabase ไม่ให้อัตโนมัติ) — ให้เฉพาะคนที่ล็อกอิน ไม่ให้ anon
grant usage on schema public to authenticated;
grant select, insert, update on public.days, public.orders, public.paid_outs, public.settings to authenticated;

-- สิทธิ์: เฉพาะคนที่ล็อกอินแล้ว อ่าน เพิ่ม แก้ได้ แต่ลบไม่ได้ (บิลยกเลิกใช้ status = 'void' แทน)
alter table public.days      enable row level security;
alter table public.orders    enable row level security;
alter table public.paid_outs enable row level security;
alter table public.settings  enable row level security;

do $$
declare t text;
begin
  foreach t in array array['days','orders','paid_outs','settings'] loop
    execute format('drop policy if exists "%1$s read"   on public.%1$s', t);
    execute format('drop policy if exists "%1$s insert" on public.%1$s', t);
    execute format('drop policy if exists "%1$s update" on public.%1$s', t);
    execute format('create policy "%1$s read"   on public.%1$s for select to authenticated using (true)', t);
    execute format('create policy "%1$s insert" on public.%1$s for insert to authenticated with check (true)', t);
    execute format('create policy "%1$s update" on public.%1$s for update to authenticated using (true) with check (true)', t);
  end loop;
end $$;

-- เปิด realtime ให้หน้าจอเจ้าของเห็นยอดเด้งขึ้นทันที
do $$
begin
  begin alter publication supabase_realtime add table public.orders;    exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.days;      exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.paid_outs; exception when duplicate_object then null; end;
end $$;

-- เพิ่ม 2026-12-02: เนื้อที่เอามา/เหลือ และชามฟรี
alter table public.days add column if not exists meat_in jsonb, add column if not exists meat_left jsonb;
alter table public.orders add column if not exists note text;
alter table public.orders drop constraint if exists orders_pay_check;
alter table public.orders add constraint orders_pay_check check (pay in ('cash','qr','free'));

-- เพิ่ม 2026-12-02: สต็อกหมู (รับเข้า / ปรับยอดจากการนับจริง) ส่วนการใช้ไปคำนวณจากบิล
create table if not exists public.stock_moves (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  cut text not null check (cut in ('neck','belly','liver')),
  grams integer not null,
  kind text not null check (kind in ('in','out','count')),
  note text
);
alter table public.stock_moves add column if not exists cost_baht numeric(10,2);
alter table public.stock_moves enable row level security;
drop policy if exists "stock_moves read" on public.stock_moves;
drop policy if exists "stock_moves insert" on public.stock_moves;
create policy "stock_moves read" on public.stock_moves for select to authenticated using (true);
create policy "stock_moves insert" on public.stock_moves for insert to authenticated with check (true);
grant select, insert on public.stock_moves to authenticated;
do $$ begin begin alter publication supabase_realtime add table public.stock_moves; exception when duplicate_object then null; end; end $$;

-- รายการวัตถุดิบ (item master) สำหรับค้นหาด้วยรหัสหรือชื่อ ตอนรับเข้า/ส่งออก
-- รันครั้งเดียวใน Supabase > SQL Editor ก่อนอัปเดตแอป · รันซ้ำได้ ไม่กระทบข้อมูลเดิม
create table if not exists public.items (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  unit text not null default 'กก.',
  cost_per_unit numeric(10,2) check (cost_per_unit is null or cost_per_unit >= 0),
  cut text check (cut in ('neck','belly','liver')),
  active boolean not null default true,
  created_at timestamptz not null default now()
);
alter table public.items enable row level security;
drop policy if exists "items read" on public.items;
drop policy if exists "items insert" on public.items;
drop policy if exists "items update" on public.items;
create policy "items read" on public.items for select to authenticated using (true);
create policy "items insert" on public.items for insert to authenticated with check (true);
create policy "items update" on public.items for update to authenticated using (true) with check (true);

-- หมู 3 อย่างเดิม ผูกกับสูตรตัก (cut) เพื่อให้รายงานต้นทุนเดิมทำงานต่อ
insert into public.items (code, name, unit, cost_per_unit, cut) values
  ('P01','หมูสันคอ','กก.',181,'neck'),
  ('P02','หมูสามชั้น','กก.',185,'belly'),
  ('P03','หมูตับ','กก.',116,'liver')
on conflict (code) do nothing;

-- รายการสต็อกรู้ว่าเป็นวัตถุดิบไหน จำนวนเท่าไร หน่วยอะไร (หมูยังเก็บกรัมใน grams เหมือนเดิม)
alter table public.stock_moves add column if not exists item_id uuid references public.items(id);
alter table public.stock_moves add column if not exists qty numeric(12,3);
alter table public.stock_moves add column if not exists unit text;
alter table public.stock_moves alter column cut drop not null;
alter table public.stock_moves alter column grams drop not null;
create or replace function public.is_owner() returns boolean
language sql stable as $$ select coalesce(auth.jwt()->'app_metadata'->>'role','') = 'owner' $$;

drop policy if exists "days read" on public.days;
create policy "days read" on public.days for select to authenticated
  using (public.is_owner() or opened_at > now() - interval '2 days');
drop policy if exists "orders read" on public.orders;
create policy "orders read" on public.orders for select to authenticated
  using (public.is_owner() or created_at > now() - interval '2 days');
drop policy if exists "paid_outs read" on public.paid_outs;
create policy "paid_outs read" on public.paid_outs for select to authenticated
  using (public.is_owner() or created_at > now() - interval '2 days');
drop policy if exists "stock_moves read" on public.stock_moves;
create policy "stock_moves read" on public.stock_moves for select to authenticated
  using (public.is_owner() or created_at > now() - interval '2 days');

drop policy if exists "items insert" on public.items;
drop policy if exists "items update" on public.items;
create policy "items insert" on public.items for insert to authenticated with check (public.is_owner());
create policy "items update" on public.items for update to authenticated using (public.is_owner()) with check (public.is_owner());

-- ป้าย demo: แถวข้อมูลทดลองที่ใส่ลงฐานข้อมูลจริง (ลบได้ด้วย supabase-remove-demo.sql)
alter table public.days        add column if not exists demo boolean not null default false;
alter table public.orders      add column if not exists demo boolean not null default false;
alter table public.paid_outs   add column if not exists demo boolean not null default false;
alter table public.stock_moves add column if not exists demo boolean not null default false;
alter table public.items       add column if not exists demo boolean not null default false;
