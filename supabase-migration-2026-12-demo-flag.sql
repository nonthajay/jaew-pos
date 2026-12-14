-- ป้าย demo: แถวข้อมูลทดลองที่ใส่ลงฐานข้อมูลจริง (ลบได้ด้วย supabase-remove-demo.sql)
alter table public.days        add column if not exists demo boolean not null default false;
alter table public.orders      add column if not exists demo boolean not null default false;
alter table public.paid_outs   add column if not exists demo boolean not null default false;
alter table public.stock_moves add column if not exists demo boolean not null default false;
alter table public.items       add column if not exists demo boolean not null default false;
