-- NetUs: เรื่องเล็กความปลอดภัย (ตรวจระบบ 16 ธ.ค. 2026, บังสั่ง) — รันแล้ว
-- 1) ถอนสิทธิ์ที่ anon ไม่ได้ใช้ (TRUNCATE/REFERENCES/TRIGGER ค้างจากค่าเริ่มต้น)
revoke truncate, references, trigger on public.order_msgs, public.push_subs, public.orders from anon;
-- 2) ดัชนีค้นหาออเดอร์ด้วยเลข 8 ตัว (หน้าติดตามออเดอร์ find_order)
create index if not exists orders_no8 on public.orders (left(id::text, 8)) where web;
-- ไม่ได้ย้าย pg_net ออกจาก public: ย้ายไม่ได้ (non-relocatable) ต้องถอนแล้วลงใหม่ ซึ่งจะทำให้แจ้งเตือน/ลบอัตโนมัติสะดุด
