-- สั่งซื้อในเว็บ + สลิป + แชต (ซินสั่ง 15 ธ.ค. 2026)
-- ลำดับ: ลูกค้าเลือกแบบ → สแกนจ่าย → อัปสลิป (status 'paid') → กรอกฟอร์ม (status 'pending') → ร้านตรวจสลิป+งาน → อนุมัติ
alter table public.orders drop constraint if exists orders_status_check;
alter table public.orders add constraint orders_status_check check (status in ('paid','pending','approved','rejected'));
alter table public.orders add column if not exists web boolean not null default false;
alter table public.orders add column if not exists tpl text;
alter table public.orders add column if not exists pay text check (pay in ('sent','ok','bad'));
alter table public.orders add column if not exists slip text;
alter table public.orders add column if not exists token uuid not null default gen_random_uuid();
alter table public.orders add column if not exists nick text;
alter table public.orders add column if not exists unread int not null default 0;
alter table public.orders add column if not exists last_msg_at timestamptz;

create table if not exists public.order_msgs(
  id bigserial primary key,
  order_id uuid not null references public.orders(id) on delete cascade,
  who text not null check (who in ('c','s')),
  body text not null check (length(body) between 1 and 1000),
  created_at timestamptz not null default now()
);
create index if not exists order_msgs_order on public.order_msgs(order_id,id);
alter table public.order_msgs enable row level security;
drop policy if exists owner_all on public.order_msgs;
create policy owner_all on public.order_msgs for all to authenticated using (true) with check (true);
grant select,insert,update,delete on public.order_msgs to authenticated, service_role;
grant usage,select on sequence public.order_msgs_id_seq to authenticated, service_role;

-- ลูกค้ากดซื้อ + ส่งสลิป (สลิปอัปไว้ที่ orders/<id>/slip.* ก่อนเรียก)
create or replace function public.buy_order(p_id uuid, p_tpl text, p_slip text, p_nick text default null)
returns jsonb language plpgsql security definer set search_path=public as $$
declare t uuid;
begin
  if p_id is null or p_tpl not in ('gacha','cinema','ocean','bloom','wish','vip') then raise exception 'bad order'; end if;
  if p_slip is null or p_slip not like 'orders/'||p_id::text||'/slip.%' then raise exception 'bad slip'; end if;
  insert into public.orders(id,status,data,web,tpl,pay,slip,nick,unread)
    values (p_id,'paid',jsonb_build_object('tpl',p_tpl),true,p_tpl,'sent',p_slip,left(nullif(trim(p_nick),''),60),1)
    returning token into t;
  return jsonb_build_object('no',upper(left(p_id::text,8)),'token',t);
end $$;
revoke all on function public.buy_order(uuid,text,text,text) from public;
grant execute on function public.buy_order(uuid,text,text,text) to anon, authenticated;

-- ส่งสลิปใหม่ (กรณีร้านบอกว่าสลิปไม่ถูก)
create or replace function public.resend_slip(p_id uuid, p_token uuid, p_slip text)
returns void language plpgsql security definer set search_path=public as $$
begin
  if p_slip is null or p_slip not like 'orders/'||p_id::text||'/slip%' then raise exception 'bad slip'; end if;
  update public.orders set slip=p_slip,pay='sent',unread=unread+1 where id=p_id and token=p_token and web;
  if not found then raise exception 'not found'; end if;
end $$;
revoke all on function public.resend_slip(uuid,uuid,text) from public;
grant execute on function public.resend_slip(uuid,uuid,text) to anon, authenticated;

-- หน้าออเดอร์ของลูกค้า: สถานะ + แชต (ต้องมี token)
create or replace function public.my_order(p_id uuid, p_token uuid)
returns jsonb language sql security definer set search_path=public stable as $$
  select jsonb_build_object('no',upper(left(o.id::text,8)),'tpl',o.tpl,'status',o.status,'pay',o.pay,'created_at',o.created_at,
    'filled',o.status in ('pending','approved') or (o.data ? 'from'),
    'code',case when o.status='approved' and o.purged_at is null and (o.expires_at is null or o.expires_at>now()) then o.code end,
    'plan',o.plan,'expires_at',o.expires_at,
    'msgs',coalesce((select jsonb_agg(jsonb_build_object('id',m.id,'who',m.who,'body',m.body,'at',m.created_at) order by m.id) from public.order_msgs m where m.order_id=o.id),'[]'::jsonb))
  from public.orders o where o.id=p_id and o.token=p_token and o.web
$$;
revoke all on function public.my_order(uuid,uuid) from public;
grant execute on function public.my_order(uuid,uuid) to anon, authenticated;

-- ลูกค้าส่งข้อความ (กันสแปม: ไม่เกิน 20 ข้อความต่อ 10 นาที)
create or replace function public.send_msg(p_id uuid, p_token uuid, p_body text)
returns void language plpgsql security definer set search_path=public as $$
begin
  if not exists(select 1 from public.orders where id=p_id and token=p_token and web) then raise exception 'not found'; end if;
  if length(trim(coalesce(p_body,'')))=0 then raise exception 'empty'; end if;
  if (select count(*) from public.order_msgs where order_id=p_id and who='c' and created_at>now()-interval '10 minutes')>=20 then raise exception 'too many'; end if;
  insert into public.order_msgs(order_id,who,body) values (p_id,'c',left(trim(p_body),1000));
  update public.orders set unread=unread+1,last_msg_at=now() where id=p_id;
end $$;
revoke all on function public.send_msg(uuid,uuid,text) from public;
grant execute on function public.send_msg(uuid,uuid,text) to anon, authenticated;

-- ลูกค้าส่งฟอร์มเข้าออเดอร์ที่ซื้อไว้ (แก้ซ้ำได้จนกว่าร้านอนุมัติ)
create or replace function public.submit_paid(p_id uuid, p_token uuid, p_data jsonb)
returns text language plpgsql security definer set search_path=public as $$
begin
  if p_data is null then raise exception 'missing'; end if;
  update public.orders set data=p_data||jsonb_build_object('tpl',tpl),status='pending',unread=unread+1
    where id=p_id and token=p_token and web and status in ('paid','pending');
  if not found then raise exception 'ออเดอร์นี้แก้ไม่ได้แล้ว'; end if;
  return upper(left(p_id::text,8));
end $$;
revoke all on function public.submit_paid(uuid,uuid,jsonb) from public;
grant execute on function public.submit_paid(uuid,uuid,jsonb) to anon, authenticated;

-- realtime ให้หลังบ้านเด้งทันที
do $$ begin
  begin alter publication supabase_realtime add table public.orders; exception when others then null; end;
  begin alter publication supabase_realtime add table public.order_msgs; exception when others then null; end;
end $$;
