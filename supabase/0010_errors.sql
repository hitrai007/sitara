-- Sitara 0010: error reports, the minimum app version and usage watching (v0.9.6, 6 Dec 2026).
-- Paste into Supabase: SQL Editor, New query, Run. Safe to run twice. Run AFTER 0009_analytics.sql.
--
-- Why this exists (error plan, decided by Hitesh 6 Dec 2026; docs/HANDBOOK.md "When things go
-- wrong"): every fault must end on a calm screen for the person AND leave a trace we can read. On
-- 6 Dec two bugs (a day that loaded forever, a Send button that did nothing on iPhone) left no
-- trace at all. This file adds the place those traces go.
--
-- What it stores: what failed, where, on which app version and platform, and how long it waited.
--   NEVER an account id, a name, birth details, places, typed text or invite codes. Error reports
--   are deliberately NOT linked to the person (decision 1): the App Store label stays "Other
--   Diagnostic Data, not linked". Rows are deleted after 90 days.
--
-- Changes:
--   ops_events          one row per failure, from the app (through the `events` function, which
--                       strips the account id) or from a server function.
--   app_config          small public settings the app reads on start: the lowest app version still
--                       served (min_version_android, min_version_ios) and the usage limits the
--                       alert checks against. Readable by the app, changed only in the SQL Editor.
--   ops_usage()         database and storage size in bytes, for the 80% usage alert.
--   analytics.errors    counts per day by source, where, code, version and platform.
--   cron job            daily at 03:40 UTC, rows older than 90 days are deleted.

-- 1. Failure records --------------------------------------------------------------------------------

create table if not exists public.ops_events (
  id bigint generated always as identity primary key,
  at timestamptz not null default now(),
  source text not null check (source in ('app', 'server')),
  -- server: the function ('refresh', 'person', 'notify', 'writer', ...); app: null
  fn text,
  -- what failed, from a fixed list (app: timeout, offline, server_error, bad_answer, share_failed,
  -- upload_failed, save_failed, version_blocked; server: slow_write, server_error, person_failed,
  -- writer_api_error, writer_failed_checks, note_failed)
  code text not null check (code ~ '^[a-z_]{2,40}$'),
  -- app: the screen or action ('today', 'tomorrow', 'person', 'share_wish', ...)
  where_ text check (where_ is null or where_ ~ '^[a-z_]{2,40}$'),
  version text check (version is null or version ~ '^[0-9]+\.[0-9]+\.[0-9]+$'),
  platform text check (platform is null or platform in ('android', 'ios')),
  os text check (os is null or length(os) <= 20),
  wait_s int check (wait_s is null or wait_s between 0 and 600),
  -- server only, short and technical (an API status, a database message). Never personal data:
  -- functions that handle birth details (person) record no detail at all.
  detail text check (detail is null or length(detail) <= 200)
);
create index if not exists ops_events_at on public.ops_events (at desc);
create index if not exists ops_events_code_at on public.ops_events (code, at desc);
alter table public.ops_events enable row level security;
-- No policies and no grants to anon or authenticated: only the server (service role) writes and
-- reads it.
revoke all on public.ops_events from public, anon, authenticated;
grant all on public.ops_events to service_role;

-- Daily at 03:40 UTC: error reports older than 90 days are deleted (privacy policy: "kept for 90 days").
select cron.unschedule('sitara-ops-clean') where exists (select 1 from cron.job where jobname = 'sitara-ops-clean');
select cron.schedule('sitara-ops-clean', '40 3 * * *',
  $$delete from public.ops_events where at < now() - interval '90 days'$$);

-- 2. Settings the app reads -----------------------------------------------------------------------

create table if not exists public.app_config (
  key text primary key,
  value text not null,
  note text
);
alter table public.app_config enable row level security;
drop policy if exists "app config read" on public.app_config;
create policy "app config read" on public.app_config for select to anon, authenticated using (true);
grant select on public.app_config to anon, authenticated;
grant all on public.app_config to service_role;

insert into public.app_config (key, value, note) values
  ('min_version_android', '0.9.0', 'Android builds below this show "A new version of Sitara is ready" with Update. Raise only after the new build is live on Play.'),
  ('min_version_ios', '0.9.0', 'Same for iPhone. Raise only after the new build is live on the App Store or TestFlight.'),
  ('limit_db_bytes', '524288000', 'Supabase database size limit (Free 500 MB; Pro 8 GB = 8589934592). Alert at 80%.'),
  ('limit_storage_bytes', '1073741824', 'Supabase Storage limit (Free 1 GB; Pro 100 GB = 107374182400). Alert at 80%.')
on conflict (key) do nothing;

-- 3. Usage, for the 80% alert -----------------------------------------------------------------------

create or replace function public.ops_usage()
returns table (db_bytes bigint, storage_bytes bigint)
language sql security definer set search_path = public, storage as $$
  select pg_database_size(current_database())::bigint,
         coalesce((select sum((metadata->>'size')::bigint) from storage.objects), 0)::bigint;
$$;
revoke all on function public.ops_usage() from public, anon, authenticated;
grant execute on function public.ops_usage() to service_role;

-- 4. Report view ------------------------------------------------------------------------------------

create or replace view analytics.errors as
  select date_trunc('day', at)::date as day, source, coalesce(fn, where_) as place, code, version, platform,
         count(*) as n, round(avg(wait_s)) as avg_wait_s
  from public.ops_events
  group by 1, 2, 3, 4, 5, 6
  order by 1 desc, n desc;
revoke all on analytics.errors from public, anon, authenticated;
grant select on analytics.errors to service_role;
