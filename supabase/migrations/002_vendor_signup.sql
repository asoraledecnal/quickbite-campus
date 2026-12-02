-- 002 (Dec 2, 2026): stall owner sign-up and approval, vendor-editable hours,
-- column rights, Manila day in slot_counts, approved check in place_order.
-- For a project that already ran schema.sql. Safe to re-run. Keeps all data.

alter table public.stores add column if not exists approved boolean not null default true;
alter table public.stores drop constraint if exists stores_hours_check;
alter table public.stores add constraint stores_hours_check
  check (opens_at >= 0 and closes_at <= 1440 and closes_at - opens_at >= 10);

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  r text := coalesce(meta->>'role', 'other');
  who text := coalesce(nullif(trim(meta->>'name'), ''), split_part(new.email, '@', 1));
  sid text;
begin
  if r = 'vendor' and coalesce(trim(meta->>'stall_name'), '') <> '' then
    sid := 'st-' || substr(replace(new.id::text, '-', ''), 1, 10);
    insert into stores (id, name, location, opens_at, closes_at, icon, is_open, approved)
    values (sid, left(trim(meta->>'stall_name'), 40),
            coalesce(nullif(left(trim(meta->>'location'), 40), ''), 'Main canteen'),
            coalesce((meta->>'opens_at')::int, 420), coalesce((meta->>'closes_at')::int, 1020),
            'riceBowl', true, false);
    insert into profiles (id, name, email, role, store_id) values (new.id, who, new.email, 'vendor', sid);
    return new;
  end if;
  if r not in ('student','faculty','staff','guard','other') then r := 'other'; end if;
  insert into profiles (id, name, email, role) values (new.id, who, new.email, r);
  return new;
end $$;

drop policy if exists "stores readable" on public.stores;
create policy "stores readable"  on public.stores     for select to authenticated
  using (approved or id = public.my_store());
drop policy if exists "menu readable" on public.menu_items;
create policy "menu readable"    on public.menu_items for select to authenticated
  using (store_id = public.my_store() or exists (select 1 from public.stores s where s.id = store_id and s.approved));

revoke update on public.stores from authenticated, anon;
grant update (name, opens_at, closes_at, is_open, photo_url) on public.stores to authenticated;
revoke update on public.menu_items from authenticated, anon;
grant update (name, category, price, is_available, daily_limit, photo_url, archived) on public.menu_items to authenticated;

create or replace function public.slot_counts()
returns table (slot_id text, booked int)
language sql stable security definer set search_path = public as $$
  select o.slot_id, count(*)::int from orders o
  -- Start of today in Manila (the database clock runs in UTC).
  where o.status <> 'cancelled'
    and o.slot_start >= (date_trunc('day', now() at time zone 'Asia/Manila') at time zone 'Asia/Manila')
  group by o.slot_id
$$;

create or replace function public.place_order(
  p_store_id text, p_slot_id text, p_slot_start timestamptz,
  p_items jsonb, p_method text, p_paid boolean)
returns uuid
language plpgsql security definer set search_path = public as $$
declare
  me profiles%rowtype;
  st stores%rowtype;
  it jsonb;
  mi menu_items%rowtype;
  q int;
  sold int;
  sub int := 0;
  booked int;
  local_start time := (p_slot_start at time zone 'Asia/Manila')::time;
  start_min int := extract(hour from local_start)::int * 60 + extract(minute from local_start)::int;
  new_id uuid := gen_random_uuid();
  new_code text;
begin
  select * into me from profiles where id = auth.uid();
  if not found then raise exception 'Please sign in again.'; end if;
  if me.role in ('vendor','admin') then raise exception 'Vendor accounts cannot place orders.'; end if;

  select * into st from stores where id = p_store_id for update;
  if not found then raise exception 'This stall no longer exists.'; end if;
  if not st.approved then raise exception '% is not open on QuickBite yet.', st.name; end if;
  if not st.is_open then raise exception '% is not taking orders right now.', st.name; end if;
  if p_slot_start <= now() then raise exception 'That pickup time has passed. Choose another slot.'; end if;
  if start_min < st.opens_at or start_min + 10 > st.closes_at then
    raise exception 'That pickup time is outside the stall''s opening hours.';
  end if;
  if p_slot_id <> p_store_id || '@' || to_char(p_slot_start at time zone 'Asia/Manila', 'YYYY-MM-DD"T"HH24:MI') then
    raise exception 'Invalid pickup slot.';
  end if;

  select count(*) into booked from orders where slot_id = p_slot_id and status <> 'cancelled';
  if booked >= qb_slot_capacity() then raise exception 'That pickup slot just filled up. Choose another one.'; end if;

  if jsonb_array_length(p_items) = 0 then raise exception 'Your order is empty.'; end if;
  if not p_paid then raise exception 'Payment did not go through. You were not charged.'; end if;

  new_code := 'QB-' || lpad((floor(random() * 9000) + 1000)::int::text, 4, '0');
  while exists (select 1 from orders where code = new_code) loop
    new_code := 'QB-' || lpad((floor(random() * 9000) + 1000)::int::text, 4, '0');
  end loop;

  insert into orders (id, code, customer_id, customer_name, customer_role, store_id, slot_id, slot_start,
                      subtotal, slot_fee, history, payment_method, payment_status, payment_ref)
  values (new_id, new_code, me.id, me.name, me.role, p_store_id, p_slot_id, p_slot_start,
          0, qb_slot_fee(), jsonb_build_object('placed', now()), p_method, 'succeeded',
          'DEMO-' || upper(substr(md5(new_id::text), 1, 8)));

  for it in select * from jsonb_array_elements(p_items) loop
    q := (it->>'quantity')::int;
    select * into mi from menu_items where id = it->>'menu_item_id' and store_id = p_store_id for update;
    if not found or mi.archived then raise exception 'A dish in your order is no longer on the menu.'; end if;
    if not mi.is_available then raise exception '% is sold out.', mi.name; end if;
    if mi.daily_limit is not null then
      select coalesce(s.sold, 0) into sold from stock_today() s where s.menu_item_id = mi.id;
      if coalesce(sold, 0) + q > mi.daily_limit then
        raise exception 'Only % left of %.', greatest(mi.daily_limit - coalesce(sold, 0), 0), mi.name;
      end if;
    end if;
    insert into order_items values (new_id, mi.id, mi.name, mi.price, q);
    sub := sub + mi.price * q;
  end loop;

  update orders set subtotal = sub where id = new_id;
  return new_id;
end $$;
