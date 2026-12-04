-- 004: pickup without typing the code (v0.3.3).
-- A ready order is finished when the stall's vendor taps "Picked up" or the
-- customer taps "I got my food". Run once on a project that already ran
-- schema.sql and migrations 002-003. confirm_pickup stays so older APKs
-- (v0.3.2 and below) still work.

create or replace function public.mark_picked_up(p_order uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  update orders set status = 'pickedUp', history = history || jsonb_build_object('pickedUp', now())
  where id = p_order and status = 'ready'
    and (store_id = public.my_store() or customer_id = auth.uid());
  if not found then raise exception 'This order is not ready for pickup.'; end if;
end $$;

revoke execute on function public.mark_picked_up(uuid) from public, anon;
grant execute on function public.mark_picked_up(uuid) to authenticated;
