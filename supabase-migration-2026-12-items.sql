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
