-- ลบข้อมูลทดลองออกจากฐานข้อมูลจริง (รันก่อนเริ่มขายจริง) ยอดจริงไม่ถูกแตะ
begin;
delete from public.orders      where demo;
delete from public.paid_outs   where demo;
delete from public.stock_moves where demo;
delete from public.days        where demo;
delete from public.items       where demo and id not in (select item_id from public.stock_moves where item_id is not null);
commit;
