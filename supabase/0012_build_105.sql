-- Sitara 1.0.5: a friend who joins again, accounts nobody opens, and the good-hour note. Paste into Supabase: SQL Editor,
-- New query, Run. Safe to run more than once. Run it before the 1.0.5 build reaches people.
--
-- 1. A friend who joins again on the same link (docs/NEXT-BUILD.md 1.0.5 item 2).
--    A reinstall gives the friend a new anonymous account (Android backup is off since build 20, and
--    an iPhone reinstall loses the keychain session too). Before, accepting the same invite again did
--    nothing ("on conflict do nothing"), so the inviter stayed linked to the abandoned old account and
--    never saw the new one. Now the link moves to the new account, but only when the name and birth
--    date match the person who joined first. That keeps a forwarded link from handing someone else's
--    chart to the inviter: a stranger who taps it changes nothing, as before.
--
-- 2. Accounts nobody has opened for 12 months are deleted (item 3; Hitesh, 12 Dec 2026).
--    GDPR and India's DPDP Act expect personal data to be kept no longer than needed. Someone who just
--    uninstalls leaves their account behind, and after a reinstall they can't reach it to delete it.
--    Daily at 03:40 UTC, every account whose last open (profiles.last_open_at, written by the refresh
--    function on each open, 0008) is more than 12 months ago is deleted, and so is any account that
--    never opened a reading and was created more than 12 months ago. Deleting the auth.users row
--    cascades to the profile, readings, invites, friend links and push devices (0003). A friend linked
--    to a deleted account goes back to "added by you" on the inviter's phone (1.0.5 item 1). The
--    privacy policy says so (approved 13 Dec 2026): "If you don't open Sitara for 12 months, we
--    delete your account and everything in it."

create or replace function public.accept_invite(p_code text, p_name text, p_details jsonb)
returns boolean
language plpgsql security definer set search_path = public as $$
declare v_inviter uuid;
begin
  select inviter into v_inviter from public.invites where code = p_code;
  if v_inviter is null or v_inviter = auth.uid() then return false; end if;
  insert into public.friend_links (code, inviter, invitee, invitee_name, invitee_details)
  values (p_code, v_inviter, auth.uid(), p_name, p_details)
  on conflict (code) do update
    set invitee = excluded.invitee,
        invitee_name = excluded.invitee_name,
        invitee_details = excluded.invitee_details,
        joined_at = now()
    where friend_links.invitee <> excluded.invitee
      and lower(btrim(friend_links.invitee_name)) = lower(btrim(excluded.invitee_name))
      and friend_links.invitee_details->>'dob' = excluded.invitee_details->>'dob';
  update public.invites set prefill = null where code = p_code;  -- used: the pre-filled details go
  return true;
end;
$$;

revoke all on function public.accept_invite(text, text, jsonb) from public, anon;
grant execute on function public.accept_invite(text, text, jsonb) to authenticated;

create or replace function public.delete_unopened_accounts()
returns integer
language plpgsql security definer set search_path = public as $$
declare n integer;
begin
  delete from auth.users u
  where u.created_at < now() - interval '12 months'
    and not exists (
      select 1 from public.profiles p
      where p.user_id = u.id and p.last_open_at >= now() - interval '12 months'
    );
  get diagnostics n = row_count;
  return n;
end;
$$;

revoke all on function public.delete_unopened_accounts() from public, anon, authenticated;

select cron.unschedule('sitara-unopened-accounts') where exists (select 1 from cron.job where jobname = 'sitara-unopened-accounts');
select cron.schedule('sitara-unopened-accounts', '40 3 * * *', $$select public.delete_unopened_accounts()$$);

-- ---------------------------------------------------------------------------------------------------
-- 3. The good-hour note option (1.0.5, docs/daily-note.md section 2). A phone's note can now come
--    "when my good hour starts" instead of at a fixed time. note_mode is 'time' (the old behaviour,
--    note_minutes) or 'hour' (the notify function sends as that day's good hour starts in the profile
--    city; if the hour starts before 7am or at 9pm or later, it sends at 7am instead). Still one note
--    per phone per day (last_sent_date). Existing rows stay 'time'.
--    The app's save call gains p_mode. The old 4-argument function is dropped so the call is never
--    ambiguous; apps older than 1.0.5 still work, because they name only the first four arguments and
--    p_mode has a default.
-- ---------------------------------------------------------------------------------------------------
alter table public.push_devices add column if not exists note_mode text not null default 'time';
alter table public.push_devices drop constraint if exists push_devices_note_mode;
alter table public.push_devices add constraint push_devices_note_mode check (note_mode in ('time', 'hour'));

drop function if exists public.save_push_device(text, text, int, boolean);
create or replace function public.save_push_device(
  p_token text, p_platform text, p_minutes int, p_paused boolean, p_mode text default 'time')
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  insert into public.push_devices (token, user_id, platform, note_minutes, paused, note_mode, updated_at)
  values (p_token, auth.uid(), p_platform, p_minutes, p_paused, coalesce(p_mode, 'time'), now())
  on conflict (token) do update set
    -- A token that moved to a new account starts fresh, so the new account's first note is not skipped.
    last_sent_date = case when push_devices.user_id = auth.uid() then push_devices.last_sent_date end,
    user_id = auth.uid(), platform = excluded.platform, note_minutes = excluded.note_minutes,
    paused = excluded.paused, note_mode = excluded.note_mode, updated_at = now();
end;
$$;
revoke all on function public.save_push_device(text, text, int, boolean, text) from public, anon;
grant execute on function public.save_push_device(text, text, int, boolean, text) to authenticated;
