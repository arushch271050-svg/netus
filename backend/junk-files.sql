-- NetUs: หาไฟล์ขยะ (บังสั่ง 16 ธ.ค. 2026) — รันแล้ว
-- ไฟล์ขยะ = ไฟล์ใน media/orders/<โฟลเดอร์>/ ที่ไม่มีออเดอร์เลขเดียวกับโฟลเดอร์ และไฟล์ล่าสุดในโฟลเดอร์อัปเกิน 1 วันแล้ว
-- (กันลบไฟล์ของลูกค้าที่กำลังกรอกฟอร์มอยู่ เพราะฟอร์มอัปไฟล์ก่อนแล้วค่อยสร้างออเดอร์)
-- ฟังก์ชันนี้แค่ "หา" ไม่ลบ · ลบจริงเฉพาะตอนร้านกดยืนยันในหลังบ้าน (กล่อง "ไฟล์ขยะ")
create or replace function public.junk_files()
returns table(folder text, name text, size bigint, mime text, created_at timestamptz)
language sql stable security definer set search_path = public as $$
  with f as (
    select split_part(o.name,'/',2) folder, o.name, coalesce((o.metadata->>'size')::bigint,0) size,
           o.metadata->>'mimetype' mime, o.created_at
    from storage.objects o where o.bucket_id='media' and o.name like 'orders/%')
  select f.* from f
  where not exists (select 1 from public.orders r where r.id::text = f.folder)
    and (select max(g.created_at) from f g where g.folder = f.folder) < now() - interval '1 day'
  order by f.folder, f.name
$$;
revoke all on function public.junk_files() from public, anon;
grant execute on function public.junk_files() to authenticated;
