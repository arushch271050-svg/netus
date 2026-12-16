-- NetUs: กันสแปม/โค้ดแฝง (ตรวจระบบ 16 ธ.ค. 2026, บังสั่งแก้ข้อ 1+2) — รันแล้ว
-- 1) จำกัดจำนวนครั้งต่อ IP (เก็บเป็น md5 ไม่เก็บ IP จริง) + เพดานรวมทั้งร้าน
-- 2) จำกัดขนาดข้อมูลฟอร์ม 64KB
-- 3) ไม่รับข้อมูลที่มีโค้ดแฝง (onerror / onload / <script / javascript:)
-- ปรับตัวเลขได้ที่การเรียก rl_hit(ชื่อ, ครั้งต่อIP, ช่วงเวลา, เพดานรวม/ชม.)

create table if not exists public.rl (k text not null, at timestamptz not null default now());
create index if not exists rl_k_at on public.rl (k, at);
alter table public.rl enable row level security;
revoke all on public.rl from anon, authenticated;

create or replace function public.rl_hit(p_fn text, p_lim int, p_win interval, p_global int default null)
returns void language plpgsql security definer set search_path = public as $$
declare h json := nullif(current_setting('request.headers', true), '')::json;
  ip text := coalesce(h->>'cf-connecting-ip', split_part(coalesce(h->>'x-forwarded-for',''), ',', 1), 'none');
  v_k text := p_fn || ':' || md5(ip);
begin
  if (select count(*) from public.rl where rl.k = v_k and at > now() - p_win) >= p_lim then
    raise exception 'ส่งเยอะเกินไป กรุณารอสักครู่';
  end if;
  if p_global is not null and (select count(*) from public.rl where rl.k like p_fn || ':%' and at > now() - interval '1 hour') >= p_global then
    raise exception 'ตอนนี้มีคนสั่งเยอะมาก กรุณารอสักครู่แล้วลองใหม่';
  end if;
  insert into public.rl (k) values (v_k);
  if random() < 0.02 then delete from public.rl where at < now() - interval '1 day'; end if;
end $$;
revoke all on function public.rl_hit(text, int, interval, int) from public, anon, authenticated;

create or replace function public.data_ok(p jsonb) returns void language plpgsql immutable as $$
begin
  if p is null then raise exception 'missing'; end if;
  if pg_column_size(p) > 65536 then raise exception 'ข้อความยาวเกินไป กรุณาลดข้อความลงแล้วส่งใหม่'; end if;
  if p::text ~* '(onerror|onload|<\s*script|javascript:)' then raise exception 'มีข้อความบางคำที่ระบบรับไม่ได้ กรุณาแก้แล้วส่งใหม่'; end if;
end $$;
revoke all on function public.data_ok(jsonb) from public, anon, authenticated;

create or replace function public.submit_order(p_id uuid, p_data jsonb, p_contact text default null)
returns text language plpgsql security definer set search_path = public as $$
begin
  if p_id is null then raise exception 'missing'; end if;
  perform public.data_ok(p_data);
  perform public.rl_hit('submit_order', 10, interval '10 minutes', 200);
  insert into public.orders(id,data,contact) values (p_id,p_data,left(p_contact,200));
  return left(p_id::text,8);
end $$;

create or replace function public.submit_paid(p_id uuid, p_token uuid, p_data jsonb)
returns text language plpgsql security definer set search_path = public as $$
begin
  perform public.data_ok(p_data);
  perform public.rl_hit('submit_paid', 15, interval '10 minutes');
  update public.orders set data=p_data||jsonb_build_object('tpl',tpl),status='pending',unread=unread+1
    where id=p_id and token=p_token and web and status in ('paid','pending');
  if not found then raise exception 'ออเดอร์นี้แก้ไม่ได้แล้ว'; end if;
  return upper(left(p_id::text,8));
end $$;

create or replace function public.buy_order(p_id uuid, p_tpl text, p_slip text, p_nick text default null, p_pin text default null, p_plan text default 'normal', p_amount numeric default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare t uuid;
begin
  if p_id is null or p_tpl not in ('gacha','cinema','ocean','bloom','wish','vip','orbit') then raise exception 'bad order'; end if;
  if p_slip is null or p_slip not like 'orders/'||p_id::text||'/slip.%' then raise exception 'bad slip'; end if;
  if p_pin is not null and p_pin !~ '^[0-9]{4}$' then raise exception 'bad pin'; end if;
  if coalesce(p_plan,'') not in ('normal','premium') then raise exception 'bad plan'; end if;
  if p_amount is not null and (p_amount<0 or p_amount>100000) then raise exception 'bad amount'; end if;
  perform public.rl_hit('buy_order', 10, interval '10 minutes', 200);
  insert into public.orders(id,status,data,web,tpl,pay,slip,nick,unread,pin_hash,plan,amount)
    values (p_id,'paid',jsonb_build_object('tpl',p_tpl),true,p_tpl,'sent',p_slip,left(nullif(trim(p_nick),''),60),1,
      case when p_pin is null then null else extensions.crypt(p_pin, extensions.gen_salt('bf',8)) end, p_plan, p_amount)
    returning token into t;
  return jsonb_build_object('no',upper(left(p_id::text,8)),'token',t);
end $$;

create or replace function public.resend_slip(p_id uuid, p_token uuid, p_slip text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if p_slip is null or p_slip not like 'orders/'||p_id::text||'/slip%' then raise exception 'bad slip'; end if;
  perform public.rl_hit('resend_slip', 10, interval '10 minutes');
  update public.orders set slip=p_slip,pay='sent',unread=unread+1 where id=p_id and token=p_token and web;
  if not found then raise exception 'not found'; end if;
end $$;

-- find_order: นอกจากล็อกรายออเดอร์ (ผิด 5 ครั้ง 15 นาที) จำกัด 30 ครั้ง/10 นาที ต่อ IP กันเดาไล่หลายออเดอร์
create or replace function public.find_order(p_no text, p_pin text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare r record; n text := lower(regexp_replace(coalesce(p_no,''),'[^0-9a-fA-F]','','g'));
begin
  if length(n)<>8 or coalesce(p_pin,'') !~ '^[0-9]{4}$' then return jsonb_build_object('err','format'); end if;
  begin perform public.rl_hit('find_order', 30, interval '10 minutes');
  exception when others then return jsonb_build_object('err','locked'); end;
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

-- send_msg: ข้อความเกินกำหนดเป็นภาษาไทย (บังสั่ง 16 ธ.ค.) — เดิม 'too many' · จำกัด 20 ข้อความ/10 นาที เหมือนเดิม
create or replace function public.send_msg(p_id uuid, p_token uuid, p_body text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not exists(select 1 from public.orders where id=p_id and token=p_token and web) then raise exception 'not found'; end if;
  if length(trim(coalesce(p_body,'')))=0 then raise exception 'empty'; end if;
  if (select count(*) from public.order_msgs where order_id=p_id and who='c' and created_at>now()-interval '10 minutes')>=20 then
    raise exception 'ส่งข้อความเยอะเกินไป กรุณารอสักครู่';
  end if;
  insert into public.order_msgs(order_id,who,body) values (p_id,'c',left(trim(p_body),1000));
  update public.orders set unread=unread+1,last_msg_at=now() where id=p_id;
end $$;
