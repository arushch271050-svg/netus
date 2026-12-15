-- เทมเพลต Our Orbit (ซินสั่ง 16 ธ.ค. 2026): เพิ่ม 'orbit' ในรายชื่อเทมเพลตที่สั่งซื้อในเว็บได้
create or replace function public.buy_order(p_id uuid, p_tpl text, p_slip text, p_nick text default null, p_pin text default null,
  p_plan text default 'normal', p_amount numeric default null)
returns jsonb language plpgsql security definer set search_path=public as $$
declare t uuid;
begin
  if p_id is null or p_tpl not in ('gacha','cinema','ocean','bloom','wish','vip','orbit') then raise exception 'bad order'; end if;
  if p_slip is null or p_slip not like 'orders/'||p_id::text||'/slip.%' then raise exception 'bad slip'; end if;
  if p_pin is not null and p_pin !~ '^[0-9]{4}$' then raise exception 'bad pin'; end if;
  if coalesce(p_plan,'') not in ('normal','premium') then raise exception 'bad plan'; end if;
  if p_amount is not null and (p_amount<0 or p_amount>100000) then raise exception 'bad amount'; end if;
  insert into public.orders(id,status,data,web,tpl,pay,slip,nick,unread,pin_hash,plan,amount)
    values (p_id,'paid',jsonb_build_object('tpl',p_tpl),true,p_tpl,'sent',p_slip,left(nullif(trim(p_nick),''),60),1,
      case when p_pin is null then null else extensions.crypt(p_pin, extensions.gen_salt('bf',8)) end, p_plan, p_amount)
    returning token into t;
  return jsonb_build_object('no',upper(left(p_id::text,8)),'token',t);
end $$;
revoke all on function public.buy_order(uuid,text,text,text,text,text,numeric) from public;
grant execute on function public.buy_order(uuid,text,text,text,text,text,numeric) to anon, authenticated;

