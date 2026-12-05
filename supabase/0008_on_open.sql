-- Sitara engine: write on open, never rewrite (Hitesh, 5 Dec 2026). Paste into Supabase: SQL Editor,
-- New query, Run. Run after 0006. Independent of 0007_push.sql (daily note branch); either order works. Safe to run more than once.
--
-- What changes, and why:
--   profiles.last_open_at  when the person last opened the app (set by the refresh function only).
--                          The nightly batch writes tomorrow ahead only for people who opened in the
--                          last 3 days, or the last 7 with notes on. Nobody else costs anything.
--   profiles.notes_on      whether the person has the daily note turned on (set by the app).
--   engine_events          basic usage events for tuning those windows: opens with days since the
--                          last open, note taps, Tomorrow tab taps and how long a waited open took.
--                          Server only; deleted with the account (on delete cascade).
--   pending_readings       the exact template each nightly batch request was built from, so collect
--                          checks the AI answer against the same draft. Deleted once collected.

alter table public.profiles add column if not exists last_open_at timestamptz;
alter table public.profiles add column if not exists notes_on boolean not null default false;
-- The app may set notes_on on its own row; last_open_at stays server-only (no grant).
grant insert (notes_on) on public.profiles to authenticated;
grant update (notes_on) on public.profiles to authenticated;

create table if not exists public.engine_events (
  id bigserial primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  kind text not null check (kind in ('open', 'note_tap', 'tab', 'edit', 'wait')),
  days_since_open int,      -- whole days since the previous open; null on the first open
  wait_ms int,              -- for 'wait': how long the person waited for a written reading
  at timestamptz not null default now()
);
create index if not exists engine_events_user_at on public.engine_events (user_id, at desc);
alter table public.engine_events enable row level security;
revoke all on public.engine_events from authenticated, anon;

create table if not exists public.pending_readings (
  request_id text primary key,                 -- the random batch custom_id
  run_id bigint references public.engine_runs (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  date date not null,
  reading jsonb not null,                      -- the template the request was built from
  memory jsonb,                                -- its 7-day memory row, saved only with the reading
  created_at timestamptz not null default now()
);
create index if not exists pending_readings_run on public.pending_readings (run_id);
alter table public.pending_readings enable row level security;
revoke all on public.pending_readings from authenticated, anon;

grant select, insert, update, delete on public.engine_events    to service_role;
grant select, insert, update, delete on public.pending_readings to service_role;
grant usage, select on sequence public.engine_events_id_seq     to service_role;
