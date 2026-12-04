-- Sitara real engine, step 5 (D83, 4 Dec 2026). Paste into Supabase: SQL Editor, New query, Run.
-- Safe to run more than once. Run 0001, 0002 (friend loop) and 0003 (delete account, from the app) first.
--
-- What this stores, and why (D83 changes D12):
--   profiles:       one row per person: first name, birth details, current city, consent time and
--                   the computed birth chart. Needed so the server can write each day's reading.
--   readings:       one row per person per date: the finished reading the app shows.
--   reading_memory: what each day said (good hour line, rotating lines) so nothing repeats within
--                   7 days. Server only.
--   engine_runs:    one row per nightly batch, for monitoring cost and failures. Server only.
-- Each person can read only their own profile and readings. Only the server (service role, used by
-- the Edge Functions) writes readings, memory and runs. People a user adds by hand never come here
-- (D62). "Delete my data" in the app calls delete_my_account() from 0003_delete_account.sql, which
-- deletes the auth user; every table here references auth.users(id) on delete cascade, so the
-- person's profile, readings and memory go with it. engine_runs holds no personal data.

create table if not exists public.profiles (
  user_id uuid primary key default auth.uid() references auth.users (id) on delete cascade,
  first_name text not null,
  -- BirthInput (engine/src/natal.ts): date, time, time_precision, range, place {name, lat, lon, tz}.
  birth jsonb not null,
  -- Where the person is now: {name, lat, lon, tz}. Readings use this city's time zone.
  city jsonb not null,
  consent_at timestamptz not null,
  -- NatalChart (docs/chart-contract-v1.md), written by the natal Edge Function.
  natal jsonb,
  updated_at timestamptz not null default now()
);

create table if not exists public.readings (
  user_id uuid not null references auth.users (id) on delete cascade,
  date date not null,
  -- What the app shows: reading contract v0 JSON.
  reading jsonb not null,
  -- 'template' until the AI writer's version passes the validator, then 'written'.
  status text not null default 'template' check (status in ('template', 'written')),
  -- Writer record: model, prompt version, attempts, fallback, problems, tokens.
  writer jsonb,
  updated_at timestamptz not null default now(),
  primary key (user_id, date)
);

create table if not exists public.reading_memory (
  user_id uuid not null references auth.users (id) on delete cascade,
  date date not null,
  good_for text,
  lines_used jsonb not null default '[]',
  primary key (user_id, date)
);

create table if not exists public.engine_runs (
  id bigserial primary key,
  kind text not null,                 -- 'nightly' or 'collect'
  batch_id text,                      -- Anthropic Message Batch id
  requested int not null default 0,   -- readings sent to the writer
  written int not null default 0,     -- AI readings that passed the validator
  kept_template int not null default 0,
  status text not null default 'submitted' check (status in ('submitted', 'collected', 'failed', 'nothing_due')),
  input_tokens bigint not null default 0,
  output_tokens bigint not null default 0,
  usd numeric(10, 4) not null default 0,
  notes jsonb,
  started_at timestamptz not null default now(),
  finished_at timestamptz
);

create index if not exists readings_user_date on public.readings (user_id, date desc);
create index if not exists engine_runs_open on public.engine_runs (status) where status = 'submitted';

alter table public.profiles enable row level security;
alter table public.readings enable row level security;
alter table public.reading_memory enable row level security;
alter table public.engine_runs enable row level security;

-- Signed-in users: their own profile (read, create, update) and their own readings (read only).
revoke insert, update on public.profiles from authenticated;
grant select on public.profiles to authenticated;
-- Column grants: a person can set their own details, never their chart (only the server writes natal).
grant insert (user_id, first_name, birth, city, consent_at) on public.profiles to authenticated;
grant update (first_name, birth, city, consent_at) on public.profiles to authenticated;
grant select on public.readings to authenticated;
revoke all on public.reading_memory from authenticated, anon;
revoke all on public.engine_runs from authenticated, anon;

drop policy if exists "own profile read" on public.profiles;
create policy "own profile read" on public.profiles for select to authenticated using (user_id = auth.uid());
drop policy if exists "own profile create" on public.profiles;
create policy "own profile create" on public.profiles for insert to authenticated with check (user_id = auth.uid());
drop policy if exists "own profile update" on public.profiles;
create policy "own profile update" on public.profiles for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "own readings read" on public.readings;
create policy "own readings read" on public.readings for select to authenticated using (user_id = auth.uid());

-- A person's chart is the server's job: a change to birth details clears it so it is recomputed.
create or replace function public.clear_natal_on_birth_change()
returns trigger language plpgsql as $$
begin
  if new.birth is distinct from old.birth then new.natal := null; end if;
  new.updated_at := now();
  return new;
end;
$$;
drop trigger if exists profiles_birth_change on public.profiles;
create trigger profiles_birth_change before update on public.profiles
  for each row execute function public.clear_natal_on_birth_change();

-- Alerts already emailed, so each problem is sent at most once a day (server only).
create table if not exists public.alerts_sent (
  key text not null,
  day date not null,
  sent_at timestamptz not null default now(),
  primary key (key, day)
);
alter table public.alerts_sent enable row level security;
revoke all on public.alerts_sent from authenticated, anon;
