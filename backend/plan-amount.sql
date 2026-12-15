-- ลูกค้าเลือกแพ็กเกจ (30 วัน/ถาวร) + กรอกยอดที่โอน ตอนส่งสลิป (ซินสั่ง 16 ธ.ค. 2026)
alter table public.orders add column if not exists amount numeric(10,2);
drop function if exists public.buy_order(uuid,text,text,text,text);
create or replace function public.buy_order(p_id uuid, p_tpl text, p_slip text, p_nick text default null, p_pin text default null,
  p_plan text default 'normal', p_amount numeric default null)
returns jsonb language plpgsql security definer set search_path=public as $$
declare t uuid;
begin
  if p_id is null or p_tpl not in ('gacha','cinema','ocean','bloom','wish','vip') then raise exception 'bad order'; end if;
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

-- หน้าออเดอร์ลูกค้าโชว์ยอดที่กรอกด้วย
create or replace function public.my_order(p_id uuid, p_token uuid)
returns jsonb language sql security definer set search_path=public stable as $$
  select jsonb_build_object('no',upper(left(o.id::text,8)),'tpl',o.tpl,'status',o.status,'pay',o.pay,'created_at',o.created_at,
    'filled',o.status in ('pending','approved') or (o.data ? 'from'),
    'code',case when o.status='approved' and o.purged_at is null and (o.expires_at is null or o.expires_at>now()) then o.code end,
    'plan',o.plan,'amount',o.amount,'expires_at',o.expires_at,
    'msgs',coalesce((select jsonb_agg(jsonb_build_object('id',m.id,'who',m.who,'body',m.body,'at',m.created_at) order by m.id) from public.order_msgs m where m.order_id=o.id),'[]'::jsonb))
  from public.orders o where o.id=p_id and o.token=p_token and o.web
$$;
