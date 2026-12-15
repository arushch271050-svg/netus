-- ติดตามออเดอร์ด้วยเลขออเดอร์ + รหัส 4 หลัก (ซินสั่ง 16 ธ.ค. 2026)
-- ลูกค้าเผลอปัดหน้าออก → กลับเข้าหน้าออเดอร์ได้จากทุกเครื่อง · รหัสเก็บเป็น bcrypt · ผิด 5 ครั้งล็อก 15 นาที
alter table public.orders add column if not exists pin_hash text;
alter table public.orders add column if not exists pin_fail int not null default 0;
alter table public.orders add column if not exists pin_lock timestamptz;

drop function if exists public.buy_order(uuid,text,text,text);
create or replace function public.buy_order(p_id uuid, p_tpl text, p_slip text, p_nick text default null, p_pin text default null)
returns jsonb language plpgsql security definer set search_path=public as $$
declare t uuid;
begin
  if p_id is null or p_tpl not in ('gacha','cinema','ocean','bloom','wish','vip') then raise exception 'bad order'; end if;
  if p_slip is null or p_slip not like 'orders/'||p_id::text||'/slip.%' then raise exception 'bad slip'; end if;
  if p_pin is not null and p_pin !~ '^[0-9]{4}$' then raise exception 'bad pin'; end if;
  insert into public.orders(id,status,data,web,tpl,pay,slip,nick,unread,pin_hash)
    values (p_id,'paid',jsonb_build_object('tpl',p_tpl),true,p_tpl,'sent',p_slip,left(nullif(trim(p_nick),''),60),1,
      case when p_pin is null then null else extensions.crypt(p_pin, extensions.gen_salt('bf',8)) end)
    returning token into t;
  return jsonb_build_object('no',upper(left(p_id::text,8)),'token',t);
end $$;
revoke all on function public.buy_order(uuid,text,text,text,text) from public;
grant execute on function public.buy_order(uuid,text,text,text,text) to anon, authenticated;

-- คืน {o,t} เมื่อเลข+รหัสถูก · ไม่ raise (ให้ตัวนับผิดถูกบันทึก)
create or replace function public.find_order(p_no text, p_pin text)
returns jsonb language plpgsql security definer set search_path=public as $$
declare r record; n text := lower(regexp_replace(coalesce(p_no,''),'[^0-9a-fA-F]','','g'));
begin
  if length(n)<>8 or coalesce(p_pin,'') !~ '^[0-9]{4}$' then return jsonb_build_object('err','format'); end if;
  select id,token,pin_hash,pin_fail,pin_lock into r from public.orders where web and left(id::text,8)=n and pin_hash is not null limit 1;
  if not found then return jsonb_build_object('err','nf'); end if;
  if r.pin_lock is not null and r.pin_lock>now() then return jsonb_build_object('err','locked'); end if;
  if extensions.crypt(p_pin, r.pin_hash)=r.pin_hash then
    update public.orders set pin_fail=0,pin_lock=null where id=r.id;
    return jsonb_build_object('o',r.id,'t',r.token);
  end if;
  update public.orders set pin_fail=case when r.pin_fail+1>=5 then 0 else r.pin_fail+1 end,
    pin_lock=case when r.pin_fail+1>=5 then now()+interval '15 minutes' else null end where id=r.id;
  return jsonb_build_object('err','nf');
end $$;
revoke all on function public.find_order(text,text) from public;
grant execute on function public.find_order(text,text) to anon, authenticated;
