-- เพิ่มช่องราคาที่จ่ายซื้อวัตถุดิบจริง (บาท) ให้รายการรับของ
-- รันครั้งเดียวใน Supabase > SQL Editor ก่อนอัปเดตแอป · รันซ้ำได้ ไม่กระทบข้อมูลเดิม
alter table public.stock_moves
  add column if not exists cost_baht numeric(10,2);
alter table public.stock_moves
  drop constraint if exists stock_moves_cost_baht_check;
alter table public.stock_moves
  add constraint stock_moves_cost_baht_check check (cost_baht is null or cost_baht >= 0);
