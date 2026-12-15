-- Net1ove: แจ้งเตือนเด้งเข้ามือถือร้าน (ซินสั่ง 15 ธ.ค. 2026)
create table if not exists public.push_subs(
  endpoint text primary key,
  p256dh text not null,
  auth text not null,
  label text,
  created_at timestamptz not null default now()
);
alter table public.push_subs enable row level security;
drop policy if exists "owner all" on public.push_subs;
create policy "owner all" on public.push_subs for all to authenticated using (true) with check (true);
grant all on public.push_subs to authenticated, service_role;

-- ยิงไปที่ Edge Function notify ทุกครั้งที่ unread ของออเดอร์เว็บเพิ่มขึ้น
create or replace function public.notify_shop() returns trigger
language plpgsql security definer set search_path = public as $$
declare t text; b text; n8 text := upper(left(new.id::text,8)); nm text := coalesce(nullif(new.nick,''), new.data->>'from', 'ลูกค้า');
begin
  if not coalesce(new.web,false) then return new; end if;
  if tg_op = 'UPDATE' and coalesce(new.unread,0) <= coalesce(old.unread,0) then return new; end if;
  if tg_op = 'INSERT' then t := 'ออเดอร์ใหม่ #'||n8; b := nm||' ส่งสลิปแล้ว รอตรวจ';
  elsif new.slip is distinct from old.slip then t := 'สลิปใหม่ #'||n8; b := nm||' ส่งสลิปใหม่';
  elsif new.status = 'pending' and (old.status = 'paid' or new.data is distinct from old.data) then t := 'กรอกข้อมูลแล้ว #'||n8; b := nm||' ส่งงานให้ร้านตรวจ';
  else
    t := 'ข้อความจาก '||nm||' #'||n8;
    select left(body,140) into b from public.order_msgs where order_id = new.id and who = 'c' order by id desc limit 1;
  end if;
  perform net.http_post(
    url := 'https://quvpxjhajgfxvrzhyber.supabase.co/functions/v1/notify',
    headers := jsonb_build_object('x-cron-secret',(select decrypted_secret from vault.decrypted_secrets where name='netus_cron'),'Content-Type','application/json'),
    body := jsonb_build_object('title',t,'body',coalesce(b,''),'tag','o-'||n8));
  return new;
end $$;
revoke all on function public.notify_shop() from public, anon, authenticated;
drop trigger if exists orders_notify on public.orders;
create trigger orders_notify after insert or update of unread on public.orders
  for each row execute function public.notify_shop();
