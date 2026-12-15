create table if not exists public.orders(
  id uuid primary key,
  code text unique not null default encode(gen_random_bytes(8),'hex'),
  created_at timestamptz not null default now(),
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  plan text not null default 'normal' check (plan in ('normal','premium')),
  approved_at timestamptz,
  expires_at timestamptz,
  purged_at timestamptz,
  contact text,
  data jsonb not null
);
alter table public.orders enable row level security;
drop policy if exists owner_all on public.orders;
create policy owner_all on public.orders for all to authenticated using (true) with check (true);

-- customer sends an order (cannot read or change orders)
create or replace function public.submit_order(p_id uuid, p_data jsonb, p_contact text default null)
returns text language plpgsql security definer set search_path=public as $$
begin
  if p_id is null or p_data is null then raise exception 'missing'; end if;
  insert into public.orders(id,data,contact) values (p_id,p_data,left(p_contact,200));
  return left(p_id::text,8);
end $$;
revoke all on function public.submit_order(uuid,jsonb,text) from public;
grant execute on function public.submit_order(uuid,jsonb,text) to anon, authenticated;

-- partner opens the link: only approved, not expired, not purged
create or replace function public.get_order(p_code text)
returns table(id uuid, data jsonb, plan text, expires_at timestamptz)
language sql security definer set search_path=public stable as $$
  select o.id,o.data,o.plan,o.expires_at from public.orders o
  where o.code=p_code and o.status='approved' and o.purged_at is null
    and (o.expires_at is null or o.expires_at>now());
$$;
revoke all on function public.get_order(text) from public;
grant execute on function public.get_order(text) to anon, authenticated;

-- storage: public bucket for media
insert into storage.buckets(id,name,public,file_size_limit)
values ('media','media',true,52428800)
on conflict (id) do update set public=true, file_size_limit=52428800;
drop policy if exists media_anon_upload on storage.objects;
create policy media_anon_upload on storage.objects for insert to anon, authenticated
  with check (bucket_id='media' and (storage.foldername(name))[1]='orders');
drop policy if exists media_owner_all on storage.objects;
create policy media_owner_all on storage.objects for all to authenticated
  using (bucket_id='media') with check (bucket_id='media');

-- 15 ธ.ค. 2026: ซ่อนออเดอร์ในหลังบ้าน (แค่ซ่อน ไม่ลบ ไม่กระทบลิงก์)
alter table public.orders add column if not exists hidden boolean not null default false;
