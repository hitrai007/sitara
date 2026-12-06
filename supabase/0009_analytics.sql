-- Sitara 0009: first-party analytics, the good wish and invite link previews (Dec 2026).
-- Paste into Supabase: SQL Editor, New query, Run. Safe to run twice. Run AFTER 0008_on_open.sql
-- and after the website's 0003_invite_taps.sql (it redefines record_invite_tap).
--
-- Why this exists (docs/analytics.md has the full story):
--   We need to know whether Sitara works: how many people open it, how far they read, whether they
--   come back, whether they add people, send invites and good wishes, and which "coming soon" doors
--   they tap. We keep that ourselves, in the same Supabase project, instead of adding Firebase
--   Analytics or Mixpanel: no extra vendor, no advertising ids, nothing leaves our project.
--
-- What it stores: counts and choices only. Never names, birth details, places, or anything typed.
--   The app sends events in small batches to the `events` Edge Function, which keeps only the kinds
--   and fields on its whitelist (engine/src/server/events.ts) and drops everything else.
--
-- Changes:
--   engine_events.kind   allows the new app event kinds (old kinds kept).
--   engine_events.props  small JSON of whitelisted fields (for example {"section":"why","day":"today"}).
--   profiles.wish_seen   ids of good wish lines this person has been shown, newest last, so lines do
--                        not repeat (engine/src/wish.ts). Server only.
--   invites.taps         how many times an invite link was opened by a person (not a bot). The tap
--                        rows themselves are deleted after an hour, so this is the lasting count.
--   invites.story        which invite message was sent: 'birth_time' (asking a person already added
--                        for their birth time) or 'new'. Set by the app; used for counts and for
--                        the friend's join screen wording.
--   invites.prefill      story 1 only: the birth date and place the inviter typed for the friend, so
--                        the friend only adds the time. Cleared on join or after 30 days.
--   get_invite           now also returns prefill and story; accept_invite clears prefill.
--   storage invite-cards public bucket for each invite's card image (file name = invite code), shown
--                        as the link preview in WhatsApp, iMessage and others. The card shows the
--                        inviter's first name and good hour only, never birth details.
--   schema analytics     read-only views for the weekly report (Supabase SQL Editor or Table Editor).

-- 1. Events: new kinds and a props column -----------------------------------------------------------

alter table public.engine_events add column if not exists props jsonb not null default '{}';

alter table public.engine_events drop constraint if exists engine_events_kind_check;
alter table public.engine_events add constraint engine_events_kind_check check (kind in (
  -- written by the server (refresh)
  'open', 'note_tap', 'tab', 'edit', 'wait',
  -- sent by the app through the events function
  'client', 'onboard_step', 'read_depth', 'why_open', 'planet_tap',
  'people_count', 'person_added', 'person_removed', 'person_view', 'person_today',
  'share_menu', 'share_card', 'invite_sent',
  'wish_shown', 'wish_remind', 'wish_skip', 'wish_compose', 'wish_sent',
  'fake_door', 'ask_sent', 'note_prompt'
));
create index if not exists engine_events_kind_at on public.engine_events (kind, at desc);

-- 2. Good wish memory -----------------------------------------------------------------------------

alter table public.profiles add column if not exists wish_seen text[] not null default '{}';
-- No grant to authenticated: only the server (events function) writes it.

-- 3. Invite counts --------------------------------------------------------------------------------

alter table public.invites add column if not exists taps int not null default 0;
alter table public.invites add column if not exists story text
  check (story is null or story in ('birth_time', 'new'));
-- The app inserts invites itself (0001 grants insert on the table to authenticated), so it may set
-- story and prefill.

-- Story 1 invites ("I added you, could you add your birth time?") carry the birth date and birth
-- place the inviter typed for the friend, so the friend does not type them again. Never a birth
-- time, never a name. Shown only to whoever opens the invite code, cleared when the friend joins,
-- and cleared after 30 days by the daily job below. Covered by a privacy policy sentence.
alter table public.invites add column if not exists prefill jsonb;

drop function if exists public.get_invite(text);
create function public.get_invite(p_code text)
returns table (inviter_name text, inviter_details jsonb, prefill jsonb, story text)
language sql security definer set search_path = public as $$
  select i.inviter_name, i.inviter_details,
         case when i.created_at > now() - interval '30 days' then i.prefill end, i.story
  from public.invites i where i.code = p_code;
$$;
revoke all on function public.get_invite(text) from public, anon;
grant execute on function public.get_invite(text) to authenticated;

create or replace function public.accept_invite(p_code text, p_name text, p_details jsonb)
returns boolean
language plpgsql security definer set search_path = public as $$
declare v_inviter uuid;
begin
  select inviter into v_inviter from public.invites where code = p_code;
  if v_inviter is null or v_inviter = auth.uid() then return false; end if;
  insert into public.friend_links (code, inviter, invitee, invitee_name, invitee_details)
  values (p_code, v_inviter, auth.uid(), p_name, p_details)
  on conflict (code) do nothing;
  update public.invites set prefill = null where code = p_code;  -- used: the pre-filled details go
  return true;
end;
$$;

-- Daily at 03:20 UTC: pre-filled details older than 30 days are removed.
select cron.unschedule('sitara-invite-prefill') where exists (select 1 from cron.job where jobname = 'sitara-invite-prefill');
select cron.schedule('sitara-invite-prefill', '20 3 * * *',
  $$update public.invites set prefill = null where prefill is not null and created_at < now() - interval '30 days'$$);

create or replace function public.record_invite_tap(
  p_code text, p_from text, p_ip_hash text, p_platform text, p_sw int, p_sh int, p_tz text)
returns void
language plpgsql security definer set search_path = public as $$
begin
  delete from public.invite_taps where created_at < now() - interval '1 hour';
  if not exists (select 1 from public.invites where code = p_code) then return; end if;
  update public.invites set taps = taps + 1 where code = p_code;
  insert into public.invite_taps (code, from_name, ip_hash, platform, sw, sh, tz)
  values (p_code, left(p_from, 40), p_ip_hash, p_platform, p_sw, p_sh, left(p_tz, 64));
end;
$$;
revoke all on function public.record_invite_tap(text, text, text, text, int, int, text) from public, anon, authenticated;
grant execute on function public.record_invite_tap(text, text, text, text, int, int, text) to service_role;

-- Android taps go straight to Play and never call record_invite_tap, so the website counts them here.
create or replace function public.count_invite_tap(p_code text)
returns void
language sql security definer set search_path = public as $$
  update public.invites set taps = taps + 1 where code = p_code;
$$;
revoke all on function public.count_invite_tap(text) from public, anon, authenticated;
grant execute on function public.count_invite_tap(text) to service_role;

-- 4. Invite card images ---------------------------------------------------------------------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('invite-cards', 'invite-cards', true, 524288, array['image/png'])
on conflict (id) do update set public = true, file_size_limit = 524288, allowed_mime_types = array['image/png'];

-- A signed-in person may upload a card only for an invite code they created.
drop policy if exists "invite card upload" on storage.objects;
create policy "invite card upload" on storage.objects for insert to authenticated
  with check (
    bucket_id = 'invite-cards'
    and exists (select 1 from public.invites i
                where i.inviter = auth.uid() and storage.objects.name = i.code || '.png')
  );

-- Re-sending an invite on another day replaces its card (the good hour changes), so the creator may
-- also read and overwrite their own card (Storage upsert needs both).
drop policy if exists "invite card replace" on storage.objects;
create policy "invite card replace" on storage.objects for update to authenticated
  using (bucket_id = 'invite-cards'
         and exists (select 1 from public.invites i where i.inviter = auth.uid() and storage.objects.name = i.code || '.png'));
drop policy if exists "invite card read own" on storage.objects;
create policy "invite card read own" on storage.objects for select to authenticated
  using (bucket_id = 'invite-cards'
         and exists (select 1 from public.invites i where i.inviter = auth.uid() and storage.objects.name = i.code || '.png'));

-- 5. Report views (read with the service role or in the SQL Editor; closed to the app) -------------

create schema if not exists analytics;
revoke all on schema analytics from public, anon, authenticated;
grant usage on schema analytics to service_role;

-- People who opened each day (by the server's UTC date).
create or replace view analytics.daily_opens as
select (at at time zone 'utc')::date as day,
       count(distinct user_id) as people,
       count(*) filter (where kind = 'open') as opens,
       count(*) filter (where kind = 'note_tap') as from_note
from public.engine_events
where kind in ('open', 'note_tap')
group by 1 order by 1 desc;

-- Retention: of people whose first open was on day X, how many opened again on day 1, 7 and 30
-- after (counted as "opened at least once on that day or later", the usual D1/D7/D30 reading).
create or replace view analytics.retention as
with firsts as (
  select user_id, min((at at time zone 'utc')::date) as first_day
  from public.engine_events where kind in ('open', 'note_tap') group by user_id
), opens as (
  select distinct user_id, (at at time zone 'utc')::date as day
  from public.engine_events where kind in ('open', 'note_tap')
)
select f.first_day as cohort,
       count(*) as people,
       count(*) filter (where exists (select 1 from opens o where o.user_id = f.user_id and o.day >= f.first_day + 1))  as d1,
       count(*) filter (where exists (select 1 from opens o where o.user_id = f.user_id and o.day >= f.first_day + 7))  as d7,
       count(*) filter (where exists (select 1 from opens o where o.user_id = f.user_id and o.day >= f.first_day + 30)) as d30
from firsts f group by 1 order by 1 desc;

-- Onboarding funnel: people reaching each step (all time).
create or replace view analytics.onboarding as
select props->>'step' as step,
       count(distinct user_id) as people,
       count(distinct user_id) filter (where props->>'time' = 'exact') as exact_time,
       count(distinct user_id) filter (where props->>'time' = 'unknown') as no_time
from public.engine_events where kind = 'onboard_step'
group by 1
order by array_position(array['intro','name','dob','time','place','city','consent','reveal','home'], props->>'step');

-- Reading depth: how far down Today people scroll, per week.
create or replace view analytics.reading_depth as
select date_trunc('week', at)::date as week, props->>'day' as day, props->>'section' as section,
       count(distinct user_id) as people
from public.engine_events where kind = 'read_depth'
group by 1, 2, 3 order by 1 desc, 2, 3;

-- Daily note: who switched it on.
create or replace view analytics.notes as
select count(*) as profiles, count(*) filter (where notes_on) as notes_on,
       round(100.0 * count(*) filter (where notes_on) / nullif(count(*), 0), 1) as pct_on
from public.profiles where consent_at is not null;

-- People added (latest people_count per person; names never leave the phone).
create or replace view analytics.people as
with latest as (
  select distinct on (user_id) user_id, (props->>'count')::int as people,
         (props->>'with_time')::int as with_time, (props->>'on_today')::int as on_today
  from public.engine_events where kind = 'people_count' order by user_id, at desc
)
select count(*) as reporting, count(*) filter (where people > 0) as added_any,
       coalesce(sum(people), 0) as people_added, coalesce(sum(with_time), 0) as with_birth_time,
       count(*) filter (where on_today > 0) as showing_on_today,
       round(avg(people)::numeric, 2) as avg_people
from latest;

-- Growth loop per week: invites made, link taps, joins, wishes.
create or replace view analytics.growth as
with w as (select generate_series(date_trunc('week', now()) - interval '25 weeks', date_trunc('week', now()), interval '1 week')::date as week)
select w.week,
  (select count(*) from public.invites i where date_trunc('week', i.created_at)::date = w.week) as invites,
  (select count(*) from public.invites i where date_trunc('week', i.created_at)::date = w.week and i.story = 'birth_time') as asked_birth_time,
  (select coalesce(sum(i.taps), 0) from public.invites i where date_trunc('week', i.created_at)::date = w.week) as link_taps,
  (select count(*) from public.friend_links f where date_trunc('week', f.joined_at)::date = w.week) as joins,
  (select count(*) from public.engine_events e where e.kind = 'person_added' and date_trunc('week', e.at)::date = w.week) as people_added,
  (select count(*) from public.engine_events e where e.kind = 'wish_shown' and date_trunc('week', e.at)::date = w.week) as wish_cards,
  (select count(*) from public.engine_events e where e.kind = 'wish_sent' and date_trunc('week', e.at)::date = w.week) as wishes_sent
from w order by w.week desc;

-- Good wish detail: where sends start, how many in the hour, starters vs own words.
create or replace view analytics.wishes as
select date_trunc('week', at)::date as week,
  count(*) filter (where kind = 'wish_shown') as shown,
  count(*) filter (where kind = 'wish_remind') as reminders,
  count(*) filter (where kind = 'wish_skip') as not_today,
  count(*) filter (where kind = 'wish_compose') as opened_writer,
  count(*) filter (where kind = 'wish_sent') as sent,
  count(*) filter (where kind = 'wish_sent' and props->>'in_hour' = 'true') as sent_in_hour,
  count(*) filter (where kind = 'wish_sent' and props->>'edited' = 'true') as own_words
from public.engine_events
where kind in ('wish_shown', 'wish_remind', 'wish_skip', 'wish_compose', 'wish_sent')
group by 1 order by 1 desc;

-- "Coming soon" doors: demand per door and answer.
create or replace view analytics.fake_doors as
select props->>'door' as door, props->>'answer' as answer,
       count(*) as taps, count(distinct user_id) as people,
       count(*) filter (where props->>'notify' = 'true') as want_notice
from public.engine_events where kind = 'fake_door'
group by 1, 2 order by 1, 4 desc;

-- Engine health: how often the AI writer's reading was kept versus the template.
create or replace view analytics.writer as
select date_trunc('week', updated_at)::date as week, count(*) as readings,
       count(*) filter (where status = 'written') as written,
       count(*) filter (where status = 'template') as template,
       round(100.0 * count(*) filter (where status = 'written') / nullif(count(*), 0), 1) as pct_written
from public.readings group by 1 order by 1 desc;

grant select on all tables in schema analytics to service_role;
