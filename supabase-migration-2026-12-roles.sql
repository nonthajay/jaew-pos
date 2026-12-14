-- แยกสิทธิ์ เจ้าของ / พนักงาน (รันครั้งเดียว ก่อนสร้างบัญชีพนักงาน)
-- 1) บัญชีที่มีอยู่ตอนนี้ทั้งหมดเป็นเจ้าของ  2) บัญชีที่สร้างทีหลังเป็นพนักงาน
-- พนักงาน: ขาย/ลงของ/ค่าใช้จ่ายได้ เห็นข้อมูลแค่ 2 วันล่าสุด แก้รายการวัตถุดิบไม่ได้
-- เจ้าของ: เห็นทุกอย่าง

update auth.users set raw_app_meta_data = coalesce(raw_app_meta_data,'{}'::jsonb) || '{"role":"owner"}'::jsonb;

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

select email, raw_app_meta_data->>'role' as role from auth.users order by created_at;
