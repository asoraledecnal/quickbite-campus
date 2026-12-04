-- QuickBite Campus: Supabase schema
-- Run once in the Supabase dashboard: SQL Editor -> New query -> paste -> Run.
-- Safe to re-run: it drops and recreates the QuickBite objects (NOT auth users).
--
-- Money is in centavos (int), same as the app (lib/domain/models.dart).
-- Pickup slots are not stored as rows: the app builds 10-minute slots from each
-- stall's opening hours, and a slot id looks like "s1@2026-12-02T11:30".
-- The server counts orders per slot id to enforce capacity.

-- ---------- clean re-run ----------
drop function if exists public.place_order(text, text, timestamptz, jsonb, text, boolean) cascade;
drop function if exists public.cancel_order(uuid) cascade;
drop function if exists public.advance_order(uuid) cascade;
drop function if exists public.confirm_pickup(uuid, text) cascade;
drop function if exists public.stock_today() cascade;
drop function if exists public.slot_counts() cascade;
drop function if exists public.handle_new_user() cascade;
drop function if exists public.my_store() cascade;
drop function if exists public.email_for_login(text) cascade;
drop function if exists public.username_available(text) cascade;
drop function if exists public.delete_menu_item(text) cascade;
drop table if exists public.order_items cascade;
drop table if exists public.orders cascade;
drop table if exists public.menu_items cascade;
drop table if exists public.profiles cascade;
drop table if exists public.stores cascade;

-- ---------- settings ----------
-- Slot fee ₱2 confirmed Dec 2, 2026 (docs/business-model.md); capacity is still a placeholder.
-- Keep in sync with kPickupSlotFee and kSlotCapacity in the app.
create or replace function public.qb_slot_fee() returns int language sql immutable as $$ select 200 $$;      -- ₱2.00
create or replace function public.qb_slot_capacity() returns int language sql immutable as $$ select 8 $$;

-- ---------- tables ----------
create table public.stores (
  id         text primary key,
  name       text not null,
  location   text not null,
  opens_at   int  not null,          -- minutes after midnight
  closes_at  int  not null,
  icon       text not null default 'riceBowl',
  is_open    boolean not null default true,
  photo_url  text,                   -- stall picture (Storage bucket "photos")
  approved   boolean not null default true,  -- false = registered in the app, waiting for the QuickBite team
  constraint stores_hours_check check (opens_at >= 0 and closes_at <= 1440 and closes_at - opens_at >= 10)
);

create table public.profiles (
  id        uuid primary key references auth.users on delete cascade,
  name      text not null,
  email     text not null,
  role      text not null check (role in ('student','faculty','staff','guard','other','vendor','admin')),
  store_id  text references public.stores,
  username  text check (username is null or username ~ '^[A-Za-z0-9._-]{3,30}$')  -- SR-Code, nickname or vendor login name
);
create unique index profiles_username_key on public.profiles (lower(username));

create table public.menu_items (
  id            text primary key,
  store_id      text not null references public.stores on delete cascade,
  name          text not null,
  category      text not null,
  price         int  not null check (price >= 0),
  is_available  boolean not null default true,
  daily_limit   int check (daily_limit is null or daily_limit >= 1),
  photo_url     text,                -- food photo (Storage bucket "photos")
  archived      boolean not null default false,  -- removed by the vendor; kept for past orders
  check (char_length(trim(name)) between 2 and 60),
  check (price > 0 and price <= 1000000)
);

create table public.orders (
  id             uuid primary key default gen_random_uuid(),
  code           text not null unique,
  customer_id    uuid not null references public.profiles,
  customer_name  text not null,
  customer_role  text not null,
  store_id       text not null references public.stores,
  slot_id        text not null,
  slot_start     timestamptz not null,
  subtotal       int not null,
  slot_fee       int not null,
  status         text not null default 'placed'
                 check (status in ('placed','preparing','ready','pickedUp','cancelled')),
  history        jsonb not null default '{}'::jsonb,    -- status -> ISO time
  payment_method text not null check (payment_method in ('gcash','maya','cash')),
  payment_status text not null check (payment_status in ('pending','succeeded','failed','refunded')),
  payment_ref    text not null,
  created_at     timestamptz not null default now()
);
create index on public.orders (store_id, slot_id);
create index on public.orders (customer_id);

create table public.order_items (
  order_id      uuid not null references public.orders on delete cascade,
  menu_item_id  text not null references public.menu_items,
  name          text not null,
  unit_price    int not null,
  quantity      int not null check (quantity > 0),
  primary key (order_id, menu_item_id)
);

-- ---------- helpers ----------
create or replace function public.my_store() returns text
language sql stable security definer set search_path = public as $$
  select store_id from profiles where id = auth.uid() and role = 'vendor'
$$;

-- New sign-ups get a profile. Self sign-up can never make a vendor of an
-- EXISTING stall or an admin. A stall owner who registers in the app gets a
-- NEW stall with approved = false: customers cannot see it or order from it
-- until the QuickBite team approves it in the dashboard:
--   update public.stores set approved = true where id = '<stall id>';
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  r text := coalesce(meta->>'role', 'other');
  who text := coalesce(nullif(trim(meta->>'name'), ''), split_part(new.email, '@', 1));
  uname text := nullif(trim(meta->>'username'), '');
  sid text;
begin
  if r = 'vendor' and coalesce(trim(meta->>'stall_name'), '') <> '' then
    sid := 'st-' || substr(replace(new.id::text, '-', ''), 1, 10);
    insert into stores (id, name, location, opens_at, closes_at, icon, is_open, approved)
    values (sid, left(trim(meta->>'stall_name'), 40),
            coalesce(nullif(left(trim(meta->>'location'), 40), ''), 'Main canteen'),
            coalesce((meta->>'opens_at')::int, 420), coalesce((meta->>'closes_at')::int, 1020),
            'riceBowl', true, false);
    insert into profiles (id, name, email, role, store_id, username) values (new.id, who, new.email, 'vendor', sid, uname);
    return new;
  end if;
  if r not in ('student','faculty','staff','guard','other') then r := 'other'; end if;
  insert into profiles (id, name, email, role, username) values (new.id, who, new.email, r, uname);
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------- row level security ----------
alter table public.stores      enable row level security;
alter table public.profiles    enable row level security;
alter table public.menu_items  enable row level security;
alter table public.orders      enable row level security;
alter table public.order_items enable row level security;

create policy "stores readable"  on public.stores     for select to authenticated
  using (approved or id = public.my_store());
create policy "vendor edits own store" on public.stores for update to authenticated
  using (id = public.my_store()) with check (id = public.my_store());

create policy "menu readable"    on public.menu_items for select to authenticated
  using (store_id = public.my_store() or exists (select 1 from public.stores s where s.id = store_id and s.approved));
create policy "vendor edits own menu" on public.menu_items for update to authenticated
  using (store_id = public.my_store()) with check (store_id = public.my_store());
create policy "vendor adds to own menu" on public.menu_items for insert to authenticated
  with check (store_id = public.my_store());
-- No delete policy: a vendor removes a dish by setting archived = true.

-- Column rights: a vendor can never approve their own stall or move a dish
-- to another stall. (RLS picks the rows, these grants pick the columns.)
revoke update on public.stores from authenticated, anon;
grant update (name, opens_at, closes_at, is_open, photo_url) on public.stores to authenticated;
revoke update on public.menu_items from authenticated, anon;
grant update (name, category, price, is_available, daily_limit, photo_url, archived) on public.menu_items to authenticated;

create policy "own profile"      on public.profiles   for select to authenticated using (id = auth.uid());

create policy "customer or vendor reads orders" on public.orders for select to authenticated
  using (customer_id = auth.uid() or store_id = public.my_store());
create policy "read items of visible orders" on public.order_items for select to authenticated
  using (exists (select 1 from public.orders o where o.id = order_id
                 and (o.customer_id = auth.uid() or o.store_id = public.my_store())));
-- No insert/update policies on orders: every change goes through the
-- functions below, which check the order rules on the server.

-- ---------- reads that need totals across all orders ----------
-- Sold today per dish (customers cannot read other people's orders).
create or replace function public.stock_today()
returns table (menu_item_id text, sold int)
language sql stable security definer set search_path = public as $$
  select oi.menu_item_id, sum(oi.quantity)::int
  from order_items oi join orders o on o.id = oi.order_id
  where o.status <> 'cancelled'
    and (o.created_at at time zone 'Asia/Manila')::date = (now() at time zone 'Asia/Manila')::date
  group by oi.menu_item_id
$$;

-- Booked count per pickup slot (today and later).
create or replace function public.slot_counts()
returns table (slot_id text, booked int)
language sql stable security definer set search_path = public as $$
  select o.slot_id, count(*)::int from orders o
  -- Start of today in Manila (the database clock runs in UTC).
  where o.status <> 'cancelled'
    and o.slot_start >= (date_trunc('day', now() at time zone 'Asia/Manila') at time zone 'Asia/Manila')
  group by o.slot_id
$$;

-- ---------- order actions ----------
-- p_items: [{"menu_item_id":"m1","quantity":2}, ...]
-- The prototype payment is a mock; p_paid says whether it "succeeded".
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

-- Customer cancels while the order is still "placed" (refunded in the mock).
create or replace function public.cancel_order(p_order uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  update orders set status = 'cancelled', payment_status = 'refunded',
         history = history || jsonb_build_object('cancelled', now())
  where id = p_order and customer_id = auth.uid() and status = 'placed';
  if not found then raise exception 'This order can no longer be cancelled. The stall has started preparing it.'; end if;
end $$;

-- Vendor: placed -> preparing -> ready.
create or replace function public.advance_order(p_order uuid) returns void
language plpgsql security definer set search_path = public as $$
declare cur text; nxt text;
begin
  select status into cur from orders where id = p_order and store_id = public.my_store() for update;
  if not found then raise exception 'Order not found for your stall.'; end if;
  nxt := case cur when 'placed' then 'preparing' when 'preparing' then 'ready' end;
  if nxt is null then raise exception 'This order cannot move forward from "%".', cur; end if;
  update orders set status = nxt, history = history || jsonb_build_object(nxt, now()) where id = p_order;
end $$;

-- Vendor: ready -> pickedUp when the customer's code matches (used by v0.3.2 and older).
create or replace function public.confirm_pickup(p_order uuid, p_code text) returns boolean
language plpgsql security definer set search_path = public as $$
begin
  update orders set status = 'pickedUp', history = history || jsonb_build_object('pickedUp', now())
  where id = p_order and store_id = public.my_store() and status = 'ready'
    and upper(code) = upper(replace(trim(p_code), ' ', ''));   -- same rule as OrderRules.codeMatches
  return found;
end $$;

-- Vendor or customer: ready -> pickedUp, no code typed (v0.3.3).
create or replace function public.mark_picked_up(p_order uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  update orders set status = 'pickedUp', history = history || jsonb_build_object('pickedUp', now())
  where id = p_order and status = 'ready'
    and (store_id = public.my_store() or customer_id = auth.uid());
  if not found then raise exception 'This order is not ready for pickup.'; end if;
end $$;

grant execute on function public.place_order(text, text, timestamptz, jsonb, text, boolean) to authenticated;
grant execute on function public.cancel_order(uuid)          to authenticated;
grant execute on function public.advance_order(uuid)         to authenticated;
grant execute on function public.confirm_pickup(uuid, text)  to authenticated;
revoke execute on function public.mark_picked_up(uuid) from public, anon;
grant execute on function public.mark_picked_up(uuid)        to authenticated;
grant execute on function public.stock_today()               to authenticated;
grant execute on function public.slot_counts()               to authenticated;

-- ---------- sign in with SR-Code, username or stall name ----------
-- Supabase Auth signs in with an email, so the app first asks for the email
-- that belongs to a username (or to the only stall with that name).
-- Trade-off: someone who knows a username can learn its email. Student
-- emails already follow the SR-Code, so little is exposed; a production build
-- should do this lookup and the sign-in together in an Edge Function.
create or replace function public.email_for_login(p_login text) returns text
language sql stable security definer set search_path = public as $$
  select coalesce(
    (select email from profiles where lower(username) = lower(trim(p_login)) limit 1),
    (select p.email from profiles p join stores s on s.id = p.store_id
      where p.role = 'vendor' and lower(s.name) = lower(trim(p_login))
        and (select count(*) from stores s2 where lower(s2.name) = lower(trim(p_login))) = 1
      limit 1))
$$;

create or replace function public.username_available(p_username text) returns boolean
language sql stable security definer set search_path = public as $$
  select not exists (select 1 from profiles where lower(username) = lower(trim(p_username)))
$$;

grant execute on function public.email_for_login(text)    to anon, authenticated;
grant execute on function public.username_available(text) to anon, authenticated;

-- ---------- vendor deletes a dish ----------
-- Erased for good when no order ever used it. Otherwise past orders still
-- point to it (order_items), so it is archived: gone from every menu, kept
-- for the receipts. Returns true when erased.
create or replace function public.delete_menu_item(p_item text) returns boolean
language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from menu_items where id = p_item and store_id = public.my_store()) then
    raise exception 'Dish not found for your stall.';
  end if;
  if exists (select 1 from order_items where menu_item_id = p_item) then
    update menu_items set archived = true, is_available = false where id = p_item;
    return false;
  end if;
  delete from menu_items where id = p_item;
  return true;
end $$;
grant execute on function public.delete_menu_item(text) to authenticated;

-- ---------- live updates ----------
alter publication supabase_realtime add table public.stores, public.menu_items, public.orders;

-- ---------- photos (Supabase Storage) ----------
-- Public bucket: anyone can view the pictures. A vendor can only add or
-- replace files in the folder named after their own stall, e.g. "s1/...jpg".
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set public = true, file_size_limit = 5242880,
  allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'];

drop policy if exists "vendor uploads own photos" on storage.objects;
drop policy if exists "vendor replaces own photos" on storage.objects;
drop policy if exists "vendor deletes own photos" on storage.objects;
create policy "vendor uploads own photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'photos' and (storage.foldername(name))[1] = public.my_store());
create policy "vendor replaces own photos" on storage.objects for update to authenticated
  using (bucket_id = 'photos' and (storage.foldername(name))[1] = public.my_store());
create policy "vendor deletes own photos" on storage.objects for delete to authenticated
  using (bucket_id = 'photos' and (storage.foldername(name))[1] = public.my_store());

-- ---------- sample stalls and dishes (DEMO CONTENT, same as lib/data/seed.dart) ----------
insert into public.stores (id, name, location, opens_at, closes_at, icon, is_open) values
  ('s1', 'Rice Meals Stall', 'Main canteen', 420, 1020, 'riceBowl', true),
  ('s2', 'Silog Corner',     'Main canteen', 360,  840, 'egg',      true),
  ('s3', 'Snacks & Drinks',  'Main canteen', 420, 1080, 'cafe',     true),
  ('s4', 'Pancit & Noodles', 'Main canteen', 600,  960, 'noodles',  false);

insert into public.menu_items (id, store_id, name, category, price, is_available, daily_limit) values
  ('m1',  's1', 'Chicken adobo with rice',  'Rice meals', 7500, true,  null),
  ('m2',  's1', 'Tortang talong with rice', 'Rice meals', 5500, false, null),
  ('m3',  's1', 'Siomai rice (4 pcs)',      'Rice meals', 5000, true,  null),
  ('m4',  's1', 'Pork sinigang with rice',  'Rice meals', 8000, true,  20),
  ('m5',  's1', 'Fried chicken with rice',  'Rice meals', 7000, true,  null),
  ('m6',  's1', 'Extra rice',               'Sides',      1500, true,  null),
  ('m7',  's1', 'Bottled water',            'Drinks',     2000, true,  null),
  ('m8',  's2', 'Tapsilog',                 'Silog',      7500, true,  null),
  ('m9',  's2', 'Longsilog',                'Silog',      6500, true,  null),
  ('m10', 's2', 'Tocilog',                  'Silog',      6500, true,  15),
  ('m11', 's2', 'Hotsilog',                 'Silog',      5500, true,  null),
  ('m12', 's2', 'Iced tea',                 'Drinks',     2500, true,  null),
  ('m13', 's3', 'Turon (2 pcs)',            'Snacks',     2500, true,  null),
  ('m14', 's3', 'Banana cue',               'Snacks',     2000, true,  null),
  ('m15', 's3', 'Ham and cheese sandwich',  'Snacks',     4500, true,  null),
  ('m16', 's3', 'Iced coffee',              'Drinks',     5500, true,  null),
  ('m17', 's3', 'Buko juice',               'Drinks',     3500, false, null),
  ('m18', 's4', 'Pancit canton',            'Noodles',    6000, true,  null),
  ('m19', 's4', 'Pancit bihon',             'Noodles',    6000, true,  null),
  ('m20', 's4', 'Lomi',                     'Noodles',    7000, true,  null);

-- ---------- vendor accounts ----------
-- Vendors do not sign up in the app. To make one:
--   1. Dashboard -> Authentication -> Users -> Add user (email + password).
--   2. Then run (change the email and stall id):
--      update public.profiles set role = 'vendor', store_id = 's1', name = 'Rice Meals Stall'
--      where email = 'vendor@example.com';
