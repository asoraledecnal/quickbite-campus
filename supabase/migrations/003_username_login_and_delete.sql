-- 003 (Dec 2, 2026): sign in with SR-Code / username / stall name, and
-- vendors can delete dishes. For a project that already ran 002.
-- Safe to re-run. Keeps all data.

alter table public.profiles add column if not exists username text;
alter table public.profiles drop constraint if exists profiles_username_check;
alter table public.profiles add constraint profiles_username_check
  check (username is null or username ~ '^[A-Za-z0-9._-]{3,30}$');
create unique index if not exists profiles_username_key on public.profiles (lower(username));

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

drop policy if exists "vendor deletes own photos" on storage.objects;
create policy "vendor deletes own photos" on storage.objects for delete to authenticated
  using (bucket_id = 'photos' and (storage.foldername(name))[1] = public.my_store());
