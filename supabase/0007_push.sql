-- Sitara daily note (push notifications), 4 Dec 2026. Paste into Supabase: SQL Editor, New query, Run.
-- Safe to run more than once. Run after 0004_engine.sql and 0005_schedules.sql (it reuses their
-- vault secrets project_url and cron_secret).
--
-- What this stores, and why:
--   push_devices: one row per phone that said yes to the daily note. The push token is the address
--                 Firebase Cloud Messaging (FCM) needs to reach that phone; it is a device
--                 identifier, so it is personal data. Next to it: the time the person chose for
--                 their note (minutes after midnight in their profile city, in 15 minute steps),
--                 whether they paused it, and the city date it was last sent (so a phone never gets
--                 two notes in one day). Deleted with the account (on delete cascade), so
--                 "Delete my data" removes it too.
-- The app never writes this table directly. It calls save_push_device(), which moves a token to
-- the caller if the same phone was used by an earlier account (after Delete my data a phone keeps
-- its token but gets a new anonymous account). Only the server (the notify Edge Function, service
-- role) reads the table.

create table if not exists public.push_devices (
  token text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  platform text not null check (platform in ('android', 'ios')),
  note_minutes int not null default 420 check (note_minutes between 0 and 1425 and note_minutes % 15 = 0),
  paused boolean not null default false,
  last_sent_date date,
  updated_at timestamptz not null default now()
);
create index if not exists push_devices_user on public.push_devices (user_id);

alter table public.push_devices enable row level security;
revoke all on public.push_devices from authenticated, anon;
grant all on public.push_devices to service_role;

-- Register or update this phone for the signed-in person. Called after "Allow", whenever the token
-- changes, and whenever the time or pause setting changes.
create or replace function public.save_push_device(p_token text, p_platform text, p_minutes int, p_paused boolean)
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  insert into public.push_devices (token, user_id, platform, note_minutes, paused, updated_at)
  values (p_token, auth.uid(), p_platform, p_minutes, p_paused, now())
  on conflict (token) do update set
    -- A token that moved to a new account starts fresh, so the new account's first note is not skipped.
    last_sent_date = case when push_devices.user_id = auth.uid() then push_devices.last_sent_date end,
    user_id = auth.uid(), platform = excluded.platform, note_minutes = excluded.note_minutes,
    paused = excluded.paused, updated_at = now();
end;
$$;
revoke all on function public.save_push_device(text, text, int, boolean) from public, anon;
grant execute on function public.save_push_device(text, text, int, boolean) to authenticated;

-- notify: every 15 minutes, on the quarter hour (every time zone's quarter hours fall on these,
-- including +5:30 and +5:45).
select cron.unschedule('sitara-notify') where exists (select 1 from cron.job where jobname = 'sitara-notify');
select cron.schedule('sitara-notify', '*/15 * * * *', $$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets where name = 'project_url') || '/functions/v1/notify',
    headers := jsonb_build_object('Content-Type', 'application/json',
      'x-cron-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'cron_secret')),
    body := '{}'::jsonb, timeout_milliseconds := 120000);
$$);
