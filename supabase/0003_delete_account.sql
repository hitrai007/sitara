-- Sitara "Delete my data" (v0.9.0). Paste into Supabase: SQL Editor, New query, Run.
-- Safe to run more than once.
--
-- A signed-in user deletes their own account. Removing the auth.users row cascades to every row
-- that references it with "on delete cascade": invites and friend_links today (0001), and the
-- person's birth-details row once the engine's storage SQL adds it (it must reference
-- auth.users (id) on delete cascade too, so one call removes everything).
-- The function can only ever delete the caller: it uses auth.uid(), never an argument.

create or replace function public.delete_my_account()
returns void
language sql security definer set search_path = public as $$
  delete from auth.users where id = auth.uid();
$$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
