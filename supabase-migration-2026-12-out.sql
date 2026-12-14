-- เพิ่มประเภท "ส่งออก" (out) ให้รายการสต็อก สำหรับแท็บสต็อกในแอปพนักงาน
-- รันครั้งเดียวใน Supabase > SQL Editor ก่อนอัปเดตแอป · รันซ้ำได้ ไม่กระทบข้อมูลเดิม
alter table public.stock_moves drop constraint if exists stock_moves_kind_check;
alter table public.stock_moves add constraint stock_moves_kind_check check (kind in ('in','out','count'));
