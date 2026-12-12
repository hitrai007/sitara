-- Sitara numbers. READ ONLY (only SELECTs): safe to run any time.
-- Columns: today (since 00:00 India time), last 7 days, all time.
-- Test accounts with the first name Hitesh or Richa are left out.
-- Explained row by row in docs/analytics.md, section 6b. Saved in the Supabase SQL Editor as
-- "Sitara numbers" (Favorites). If you change this file, paste it there too.
with t as (
  select (date_trunc('day', now() at time zone 'Asia/Kolkata') at time zone 'Asia/Kolkata') as today,
         now() - interval '7 days' as week
),
me as (select user_id from public.profiles where lower(first_name) in ('hitesh', 'richa')),
ev as (select * from public.engine_events where user_id not in (select user_id from me)),
inst as (select distinct on (user_id) user_id, at, props from ev where kind = 'install' order by user_id, at),
r (n, metric, at, uid, people) as (
            select 01, 'New accounts', u.created_at, u.id, false from auth.users u where u.id not in (select user_id from me)
  union all select 02, 'Finished birth details', p.consent_at, p.user_id, false from public.profiles p where p.user_id not in (select user_id from me)
  union all select 03, 'Install: ' || coalesce(props->>'platform', '?') || ' / ' || coalesce(props->>'via', '?') || ' / ' || coalesce(props->>'source', '(none)'), at, user_id, false from inst
  union all select 10, 'People who opened the app', at, user_id, true from ev where kind in ('open', 'note_tap')
  union all select 11, 'Opens (total)', at, user_id, false from ev where kind in ('open', 'note_tap')
  union all select 12, 'Opens from the daily note', at, user_id, false from ev where kind = 'note_tap'
  union all select 13, 'People who opened "Why this reading?"', at, user_id, true from ev where kind = 'why_open'
  union all select 14, 'People who looked at Tomorrow', at, user_id, true from ev where kind = 'tab'
  union all select 20, 'Daily note: said yes', at, user_id, false from ev where kind = 'note_prompt' and props->>'result' in ('yes', 'granted')
  union all select 30, 'People added', at, user_id, false from ev where kind = 'person_added'
  union all select 31, 'Invites sent to share sheet', at, user_id, false from ev where kind = 'invite_sent'
  union all select 32, 'Invite links created', i.created_at, i.inviter, false from public.invites i where i.inviter not in (select user_id from me)
  union all select 33, 'Good wishes sent to share sheet', at, user_id, false from ev where kind = 'wish_sent'
  union all select 34, 'Share cards sent to share sheet', at, user_id, false from ev where kind = 'share_card'
  union all select 35, 'Ask Sitara / coming-soon taps', at, user_id, false from ev where kind in ('fake_door', 'ask_sent')
)
select metric, today_ist, last_7_days, all_time from (
  select n, metric,
         case when bool_or(people) then count(distinct uid) filter (where at >= (select today from t))
              else count(*) filter (where at >= (select today from t)) end as today_ist,
         case when bool_or(people) then count(distinct uid) filter (where at >= (select week from t))
              else count(*) filter (where at >= (select week from t)) end as last_7_days,
         case when bool_or(people) then count(distinct uid) else count(*) end as all_time
  from r
  group by n, metric
  union all
  select 40, 'Invite link taps (all-time count only)', null, null, (select coalesce(sum(taps), 0) from public.invites)
  union all
  select 41, 'iPhone sitara.today/get taps waiting to match (last hour only)', null, null, (select count(*) from public.install_taps)
) x
order by n, metric;
