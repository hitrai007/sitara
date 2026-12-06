-- 0011: where installs come from, daily note delivery counts, country split (v0.9.7, 6 Dec 2026).
-- Paste into Supabase: SQL Editor, New query, Run. Safe to run twice. Run after 0010 and before
-- deploying the v0.9.7 functions (events, notify).
--
-- Why (Hitesh, 6 Dec 2026, "which ad or channel brought each install"): the stores count installs,
-- but not which of our ads, posts or invites brought people who STAY. Three additions:
--
--   1. engine_events kind 'install': sent once per install by the app (app/lib/services/install_source.dart):
--      via (invite, link, campaign, store, unknown) and the channel labels our links and ads put in
--      the install link (utm_source, utm_medium, utm_campaign, utm_content). Never an invite's code
--      or sender. Tied to the account like other usage events, so a source can be compared by who
--      finishes onboarding and comes back. Deleted with the account (cascade), like all events.
--   2. note_stats: how many daily notes went out each day per platform (sent, failed, phone gone,
--      no reading yet). Totals only, no account id. With note_tap events this gives the open rate.
--   3. analytics.tz_country: the country of each time zone, from the app's own GeoNames city list
--      (the most common country among the cities in that zone). Profiles already keep the city and
--      its zone, so the country split needs no new data from anyone.
--
-- Report views (schema analytics, service role / SQL Editor only): install_sources, note_open_rate,
-- countries. See docs/analytics.md.

-- 1. The install event --------------------------------------------------------------------------------

alter table public.engine_events drop constraint if exists engine_events_kind_check;
alter table public.engine_events add constraint engine_events_kind_check check (kind in (
  -- written by the server (refresh)
  'open', 'note_tap', 'tab', 'edit', 'wait',
  -- sent by the app through the events function
  'client', 'onboard_step', 'read_depth', 'why_open', 'planet_tap',
  'people_count', 'person_added', 'person_removed', 'person_view', 'person_today',
  'share_menu', 'share_card', 'invite_sent',
  'wish_shown', 'wish_remind', 'wish_skip', 'wish_compose', 'wish_sent',
  'fake_door', 'ask_sent', 'note_prompt',
  -- v0.9.7
  'install'
));

-- 2. Daily note delivery counts -------------------------------------------------------------------------

create table if not exists public.note_stats (
  day date not null,                 -- UTC date of the notify run
  platform text not null check (platform in ('android', 'ios')),
  sent int not null default 0,       -- accepted by Firebase for delivery
  failed int not null default 0,     -- Firebase refused for another reason (also in ops_events)
  gone int not null default 0,       -- the phone's token no longer works (app removed); row deleted
  no_reading int not null default 0, -- due, but that day's reading was not written yet
  primary key (day, platform)
);
alter table public.note_stats enable row level security; -- no policies: server only
revoke all on public.note_stats from anon, authenticated;
grant all on public.note_stats to service_role;

-- Called by the notify function once per run and platform; adds to today's row.
create or replace function public.count_notes(p_platform text, p_sent int, p_failed int, p_gone int, p_no_reading int)
returns void language sql security definer set search_path = public as $$
  insert into public.note_stats (day, platform, sent, failed, gone, no_reading)
  values ((now() at time zone 'utc')::date, p_platform, p_sent, p_failed, p_gone, p_no_reading)
  on conflict (day, platform) do update set
    sent = note_stats.sent + excluded.sent, failed = note_stats.failed + excluded.failed,
    gone = note_stats.gone + excluded.gone, no_reading = note_stats.no_reading + excluded.no_reading;
$$;
revoke all on function public.count_notes(text, int, int, int, int) from public, anon, authenticated;
grant execute on function public.count_notes(text, int, int, int, int) to service_role;

-- 3. Country of each time zone (generated from app/assets/content/cities.tsv) -------------------------

create schema if not exists analytics;
create table if not exists analytics.tz_country (tz text primary key, country text not null);
alter table analytics.tz_country enable row level security; -- no policies: the report views read it with the service role
insert into analytics.tz_country (tz, country) values
  ('Africa/Abidjan', 'Ivory Coast'),
  ('Africa/Accra', 'Ghana'),
  ('Africa/Addis_Ababa', 'Ethiopia'),
  ('Africa/Algiers', 'Algeria'),
  ('Africa/Asmara', 'Eritrea'),
  ('Africa/Bamako', 'Mali'),
  ('Africa/Bangui', 'Central African Republic'),
  ('Africa/Banjul', 'Gambia'),
  ('Africa/Bissau', 'Guinea-Bissau'),
  ('Africa/Blantyre', 'Malawi'),
  ('Africa/Brazzaville', 'Republic of the Congo'),
  ('Africa/Bujumbura', 'Burundi'),
  ('Africa/Cairo', 'Egypt'),
  ('Africa/Casablanca', 'Morocco'),
  ('Africa/Ceuta', 'Spain'),
  ('Africa/Conakry', 'Guinea'),
  ('Africa/Dakar', 'Senegal'),
  ('Africa/Dar_es_Salaam', 'Tanzania'),
  ('Africa/Djibouti', 'Djibouti'),
  ('Africa/Douala', 'Cameroon'),
  ('Africa/El_Aaiun', 'Western Sahara'),
  ('Africa/Freetown', 'Sierra Leone'),
  ('Africa/Gaborone', 'Botswana'),
  ('Africa/Harare', 'Zimbabwe'),
  ('Africa/Johannesburg', 'South Africa'),
  ('Africa/Juba', 'South Sudan'),
  ('Africa/Kampala', 'Uganda'),
  ('Africa/Khartoum', 'Sudan'),
  ('Africa/Kigali', 'Rwanda'),
  ('Africa/Kinshasa', 'Democratic Republic of the Congo'),
  ('Africa/Lagos', 'Nigeria'),
  ('Africa/Libreville', 'Gabon'),
  ('Africa/Lome', 'Togo'),
  ('Africa/Luanda', 'Angola'),
  ('Africa/Lubumbashi', 'Democratic Republic of the Congo'),
  ('Africa/Lusaka', 'Zambia'),
  ('Africa/Malabo', 'Equatorial Guinea'),
  ('Africa/Maputo', 'Mozambique'),
  ('Africa/Maseru', 'Lesotho'),
  ('Africa/Mbabane', 'Eswatini'),
  ('Africa/Mogadishu', 'Somalia'),
  ('Africa/Monrovia', 'Liberia'),
  ('Africa/Nairobi', 'Kenya'),
  ('Africa/Ndjamena', 'Chad'),
  ('Africa/Niamey', 'Niger'),
  ('Africa/Nouakchott', 'Mauritania'),
  ('Africa/Ouagadougou', 'Burkina Faso'),
  ('Africa/Porto-Novo', 'Benin'),
  ('Africa/Sao_Tome', 'Sao Tome and Principe'),
  ('Africa/Tripoli', 'Libya'),
  ('Africa/Tunis', 'Tunisia'),
  ('Africa/Windhoek', 'Namibia'),
  ('America/Anchorage', 'United States'),
  ('America/Anguilla', 'Anguilla'),
  ('America/Antigua', 'Antigua and Barbuda'),
  ('America/Araguaina', 'Brazil'),
  ('America/Argentina/Buenos_Aires', 'Argentina'),
  ('America/Argentina/Catamarca', 'Argentina'),
  ('America/Argentina/Cordoba', 'Argentina'),
  ('America/Argentina/Jujuy', 'Argentina'),
  ('America/Argentina/La_Rioja', 'Argentina'),
  ('America/Argentina/Mendoza', 'Argentina'),
  ('America/Argentina/Rio_Gallegos', 'Argentina'),
  ('America/Argentina/Salta', 'Argentina'),
  ('America/Argentina/San_Juan', 'Argentina'),
  ('America/Argentina/San_Luis', 'Argentina'),
  ('America/Argentina/Tucuman', 'Argentina'),
  ('America/Argentina/Ushuaia', 'Argentina'),
  ('America/Aruba', 'Aruba'),
  ('America/Asuncion', 'Paraguay'),
  ('America/Bahia', 'Brazil'),
  ('America/Bahia_Banderas', 'Mexico'),
  ('America/Barbados', 'Barbados'),
  ('America/Belem', 'Brazil'),
  ('America/Belize', 'Belize'),
  ('America/Boa_Vista', 'Brazil'),
  ('America/Bogota', 'Colombia'),
  ('America/Boise', 'United States'),
  ('America/Campo_Grande', 'Brazil'),
  ('America/Cancun', 'Mexico'),
  ('America/Caracas', 'Venezuela'),
  ('America/Cayenne', 'French Guiana'),
  ('America/Cayman', 'Cayman Islands'),
  ('America/Chicago', 'United States'),
  ('America/Chihuahua', 'Mexico'),
  ('America/Ciudad_Juarez', 'Mexico'),
  ('America/Costa_Rica', 'Costa Rica'),
  ('America/Coyhaique', 'Chile'),
  ('America/Cuiaba', 'Brazil'),
  ('America/Curacao', 'Curacao'),
  ('America/Dawson_Creek', 'Canada'),
  ('America/Denver', 'United States'),
  ('America/Detroit', 'United States'),
  ('America/Dominica', 'Dominica'),
  ('America/Edmonton', 'Canada'),
  ('America/Eirunepe', 'Brazil'),
  ('America/El_Salvador', 'El Salvador'),
  ('America/Fortaleza', 'Brazil'),
  ('America/Glace_Bay', 'Canada'),
  ('America/Grand_Turk', 'Turks and Caicos Islands'),
  ('America/Grenada', 'Grenada'),
  ('America/Guadeloupe', 'Guadeloupe'),
  ('America/Guatemala', 'Guatemala'),
  ('America/Guayaquil', 'Ecuador'),
  ('America/Guyana', 'Guyana'),
  ('America/Halifax', 'Canada'),
  ('America/Havana', 'Cuba'),
  ('America/Hermosillo', 'Mexico'),
  ('America/Indiana/Indianapolis', 'United States'),
  ('America/Indiana/Vincennes', 'United States'),
  ('America/Jamaica', 'Jamaica'),
  ('America/Juneau', 'United States'),
  ('America/Kentucky/Louisville', 'United States'),
  ('America/Kralendijk', 'Bonaire, Saint Eustatius and Saba '),
  ('America/La_Paz', 'Bolivia'),
  ('America/Lima', 'Peru'),
  ('America/Los_Angeles', 'United States'),
  ('America/Lower_Princes', 'Sint Maarten'),
  ('America/Maceio', 'Brazil'),
  ('America/Managua', 'Nicaragua'),
  ('America/Manaus', 'Brazil'),
  ('America/Marigot', 'Saint Martin'),
  ('America/Martinique', 'Martinique'),
  ('America/Matamoros', 'Mexico'),
  ('America/Mazatlan', 'Mexico'),
  ('America/Merida', 'Mexico'),
  ('America/Mexico_City', 'Mexico'),
  ('America/Miquelon', 'Saint Pierre and Miquelon'),
  ('America/Moncton', 'Canada'),
  ('America/Monterrey', 'Mexico'),
  ('America/Montevideo', 'Uruguay'),
  ('America/Montserrat', 'Montserrat'),
  ('America/Nassau', 'Bahamas'),
  ('America/New_York', 'United States'),
  ('America/North_Dakota/New_Salem', 'United States'),
  ('America/Nuuk', 'Greenland'),
  ('America/Ojinaga', 'Mexico'),
  ('America/Panama', 'Panama'),
  ('America/Paramaribo', 'Suriname'),
  ('America/Phoenix', 'United States'),
  ('America/Port-au-Prince', 'Haiti'),
  ('America/Port_of_Spain', 'Trinidad and Tobago'),
  ('America/Porto_Velho', 'Brazil'),
  ('America/Puerto_Rico', 'Puerto Rico'),
  ('America/Punta_Arenas', 'Chile'),
  ('America/Recife', 'Brazil'),
  ('America/Regina', 'Canada'),
  ('America/Rio_Branco', 'Brazil'),
  ('America/Santarem', 'Brazil'),
  ('America/Santiago', 'Chile'),
  ('America/Santo_Domingo', 'Dominican Republic'),
  ('America/Sao_Paulo', 'Brazil'),
  ('America/St_Barthelemy', 'Saint Barthelemy'),
  ('America/St_Johns', 'Canada'),
  ('America/St_Kitts', 'Saint Kitts and Nevis'),
  ('America/St_Lucia', 'Saint Lucia'),
  ('America/St_Thomas', 'U.S. Virgin Islands'),
  ('America/St_Vincent', 'Saint Vincent and the Grenadines'),
  ('America/Swift_Current', 'Canada'),
  ('America/Tegucigalpa', 'Honduras'),
  ('America/Tijuana', 'Mexico'),
  ('America/Toronto', 'Canada'),
  ('America/Tortola', 'British Virgin Islands'),
  ('America/Vancouver', 'Canada'),
  ('America/Whitehorse', 'Canada'),
  ('America/Winnipeg', 'Canada'),
  ('Arctic/Longyearbyen', 'Svalbard and Jan Mayen'),
  ('Asia/Aden', 'Yemen'),
  ('Asia/Almaty', 'Kazakhstan'),
  ('Asia/Amman', 'Jordan'),
  ('Asia/Anadyr', 'Russia'),
  ('Asia/Aqtau', 'Kazakhstan'),
  ('Asia/Aqtobe', 'Kazakhstan'),
  ('Asia/Ashgabat', 'Turkmenistan'),
  ('Asia/Atyrau', 'Kazakhstan'),
  ('Asia/Baghdad', 'Iraq'),
  ('Asia/Bahrain', 'Bahrain'),
  ('Asia/Baku', 'Azerbaijan'),
  ('Asia/Bangkok', 'Thailand'),
  ('Asia/Barnaul', 'Russia'),
  ('Asia/Beirut', 'Lebanon'),
  ('Asia/Bishkek', 'Kyrgyzstan'),
  ('Asia/Brunei', 'Brunei'),
  ('Asia/Chita', 'Russia'),
  ('Asia/Colombo', 'Sri Lanka'),
  ('Asia/Damascus', 'Syria'),
  ('Asia/Dhaka', 'Bangladesh'),
  ('Asia/Dili', 'Timor Leste'),
  ('Asia/Dubai', 'United Arab Emirates'),
  ('Asia/Dushanbe', 'Tajikistan'),
  ('Asia/Famagusta', 'Cyprus'),
  ('Asia/Gaza', 'Palestinian Territory'),
  ('Asia/Hebron', 'Palestinian Territory'),
  ('Asia/Ho_Chi_Minh', 'Vietnam'),
  ('Asia/Hong_Kong', 'Hong Kong'),
  ('Asia/Hovd', 'Mongolia'),
  ('Asia/Irkutsk', 'Russia'),
  ('Asia/Jakarta', 'Indonesia'),
  ('Asia/Jayapura', 'Indonesia'),
  ('Asia/Jerusalem', 'Israel'),
  ('Asia/Kabul', 'Afghanistan'),
  ('Asia/Kamchatka', 'Russia'),
  ('Asia/Karachi', 'Pakistan'),
  ('Asia/Kathmandu', 'Nepal'),
  ('Asia/Kolkata', 'India'),
  ('Asia/Krasnoyarsk', 'Russia'),
  ('Asia/Kuala_Lumpur', 'Malaysia'),
  ('Asia/Kuching', 'Malaysia'),
  ('Asia/Kuwait', 'Kuwait'),
  ('Asia/Macau', 'Macao'),
  ('Asia/Magadan', 'Russia'),
  ('Asia/Makassar', 'Indonesia'),
  ('Asia/Manila', 'Philippines'),
  ('Asia/Muscat', 'Oman'),
  ('Asia/Nicosia', 'Cyprus'),
  ('Asia/Novokuznetsk', 'Russia'),
  ('Asia/Novosibirsk', 'Russia'),
  ('Asia/Omsk', 'Russia'),
  ('Asia/Oral', 'Kazakhstan'),
  ('Asia/Phnom_Penh', 'Cambodia'),
  ('Asia/Pontianak', 'Indonesia'),
  ('Asia/Pyongyang', 'North Korea'),
  ('Asia/Qatar', 'Qatar'),
  ('Asia/Qostanay', 'Kazakhstan'),
  ('Asia/Qyzylorda', 'Kazakhstan'),
  ('Asia/Riyadh', 'Saudi Arabia'),
  ('Asia/Sakhalin', 'Russia'),
  ('Asia/Samarkand', 'Uzbekistan'),
  ('Asia/Seoul', 'South Korea'),
  ('Asia/Shanghai', 'China'),
  ('Asia/Singapore', 'Singapore'),
  ('Asia/Taipei', 'Taiwan'),
  ('Asia/Tashkent', 'Uzbekistan'),
  ('Asia/Tbilisi', 'Georgia'),
  ('Asia/Tehran', 'Iran'),
  ('Asia/Thimphu', 'Bhutan'),
  ('Asia/Tokyo', 'Japan'),
  ('Asia/Tomsk', 'Russia'),
  ('Asia/Ulaanbaatar', 'Mongolia'),
  ('Asia/Urumqi', 'China'),
  ('Asia/Vientiane', 'Laos'),
  ('Asia/Vladivostok', 'Russia'),
  ('Asia/Yakutsk', 'Russia'),
  ('Asia/Yangon', 'Myanmar'),
  ('Asia/Yekaterinburg', 'Russia'),
  ('Asia/Yerevan', 'Armenia'),
  ('Atlantic/Azores', 'Portugal'),
  ('Atlantic/Bermuda', 'Bermuda'),
  ('Atlantic/Canary', 'Spain'),
  ('Atlantic/Cape_Verde', 'Cabo Verde'),
  ('Atlantic/Faroe', 'Faroe Islands'),
  ('Atlantic/Madeira', 'Portugal'),
  ('Atlantic/Reykjavik', 'Iceland'),
  ('Atlantic/South_Georgia', 'South Georgia and the South Sandwich Islands'),
  ('Atlantic/St_Helena', 'Saint Helena'),
  ('Atlantic/Stanley', 'Falkland Islands'),
  ('Australia/Adelaide', 'Australia'),
  ('Australia/Brisbane', 'Australia'),
  ('Australia/Broken_Hill', 'Australia'),
  ('Australia/Darwin', 'Australia'),
  ('Australia/Hobart', 'Australia'),
  ('Australia/Melbourne', 'Australia'),
  ('Australia/Perth', 'Australia'),
  ('Australia/Sydney', 'Australia'),
  ('Europe/Amsterdam', 'The Netherlands'),
  ('Europe/Andorra', 'Andorra'),
  ('Europe/Astrakhan', 'Russia'),
  ('Europe/Athens', 'Greece'),
  ('Europe/Belgrade', 'Serbia'),
  ('Europe/Berlin', 'Germany'),
  ('Europe/Bratislava', 'Slovakia'),
  ('Europe/Brussels', 'Belgium'),
  ('Europe/Bucharest', 'Romania'),
  ('Europe/Budapest', 'Hungary'),
  ('Europe/Chisinau', 'Moldova'),
  ('Europe/Copenhagen', 'Denmark'),
  ('Europe/Dublin', 'Ireland'),
  ('Europe/Gibraltar', 'Gibraltar'),
  ('Europe/Guernsey', 'Guernsey'),
  ('Europe/Helsinki', 'Finland'),
  ('Europe/Isle_of_Man', 'Isle of Man'),
  ('Europe/Istanbul', 'Turkey'),
  ('Europe/Jersey', 'Jersey'),
  ('Europe/Kaliningrad', 'Russia'),
  ('Europe/Kirov', 'Russia'),
  ('Europe/Kyiv', 'Ukraine'),
  ('Europe/Lisbon', 'Portugal'),
  ('Europe/Ljubljana', 'Slovenia'),
  ('Europe/London', 'United Kingdom'),
  ('Europe/Luxembourg', 'Luxembourg'),
  ('Europe/Madrid', 'Spain'),
  ('Europe/Malta', 'Malta'),
  ('Europe/Mariehamn', 'Aland Islands'),
  ('Europe/Minsk', 'Belarus'),
  ('Europe/Monaco', 'Monaco'),
  ('Europe/Moscow', 'Russia'),
  ('Europe/Oslo', 'Norway'),
  ('Europe/Paris', 'France'),
  ('Europe/Podgorica', 'Montenegro'),
  ('Europe/Prague', 'Czechia'),
  ('Europe/Riga', 'Latvia'),
  ('Europe/Rome', 'Italy'),
  ('Europe/Samara', 'Russia'),
  ('Europe/San_Marino', 'San Marino'),
  ('Europe/Sarajevo', 'Bosnia and Herzegovina'),
  ('Europe/Saratov', 'Russia'),
  ('Europe/Simferopol', 'Ukraine'),
  ('Europe/Skopje', 'North Macedonia'),
  ('Europe/Sofia', 'Bulgaria'),
  ('Europe/Stockholm', 'Sweden'),
  ('Europe/Tallinn', 'Estonia'),
  ('Europe/Tirane', 'Albania'),
  ('Europe/Ulyanovsk', 'Russia'),
  ('Europe/Vaduz', 'Liechtenstein'),
  ('Europe/Vatican', 'Vatican'),
  ('Europe/Vienna', 'Austria'),
  ('Europe/Vilnius', 'Lithuania'),
  ('Europe/Volgograd', 'Russia'),
  ('Europe/Warsaw', 'Poland'),
  ('Europe/Zagreb', 'Croatia'),
  ('Europe/Zurich', 'Switzerland'),
  ('Indian/Antananarivo', 'Madagascar'),
  ('Indian/Christmas', 'Christmas Island'),
  ('Indian/Cocos', 'Cocos Islands'),
  ('Indian/Comoro', 'Comoros'),
  ('Indian/Kerguelen', 'French Southern Territories'),
  ('Indian/Mahe', 'Seychelles'),
  ('Indian/Maldives', 'Maldives'),
  ('Indian/Mauritius', 'Mauritius'),
  ('Indian/Mayotte', 'Mayotte'),
  ('Indian/Reunion', 'Reunion'),
  ('Pacific/Apia', 'Samoa'),
  ('Pacific/Auckland', 'New Zealand'),
  ('Pacific/Bougainville', 'Papua New Guinea'),
  ('Pacific/Efate', 'Vanuatu'),
  ('Pacific/Fiji', 'Fiji'),
  ('Pacific/Funafuti', 'Tuvalu'),
  ('Pacific/Guadalcanal', 'Solomon Islands'),
  ('Pacific/Guam', 'Guam'),
  ('Pacific/Honolulu', 'United States'),
  ('Pacific/Majuro', 'Marshall Islands'),
  ('Pacific/Nauru', 'Nauru'),
  ('Pacific/Niue', 'Niue'),
  ('Pacific/Norfolk', 'Norfolk Island'),
  ('Pacific/Noumea', 'New Caledonia'),
  ('Pacific/Pago_Pago', 'American Samoa'),
  ('Pacific/Palau', 'Palau'),
  ('Pacific/Pitcairn', 'Pitcairn'),
  ('Pacific/Pohnpei', 'Micronesia'),
  ('Pacific/Port_Moresby', 'Papua New Guinea'),
  ('Pacific/Rarotonga', 'Cook Islands'),
  ('Pacific/Saipan', 'Northern Mariana Islands'),
  ('Pacific/Tahiti', 'French Polynesia'),
  ('Pacific/Tarawa', 'Kiribati'),
  ('Pacific/Tongatapu', 'Tonga'),
  ('Pacific/Wallis', 'Wallis and Futuna')
on conflict (tz) do update set country = excluded.country;

-- 4. Report views ----------------------------------------------------------------------------------------

-- Where installs come from, per week, and how each source does: finished onboarding, switched the
-- daily note on, came back on a later day and 7 or more days later. Compare sources by these, not
-- by installs alone (a cheap install that never returns is not cheap).
create or replace view analytics.install_sources as
with inst as (
  select distinct on (user_id) user_id, at, props
  from public.engine_events where kind = 'install' order by user_id, at
), opens as (
  select distinct user_id, (at at time zone 'utc')::date as day
  from public.engine_events where kind in ('open', 'note_tap')
)
select date_trunc('week', i.at)::date as week,
       i.props->>'platform' as platform,
       i.props->>'via' as via,
       coalesce(i.props->>'source', '(none)') as source,
       i.props->>'medium' as medium,
       i.props->>'campaign' as campaign,
       coalesce(c.country, '(no profile yet)') as country,
       count(*) as installs,
       count(*) filter (where exists (select 1 from public.engine_events e
         where e.user_id = i.user_id and e.kind = 'onboard_step' and e.props->>'step' = 'home')) as finished_onboarding,
       count(*) filter (where p.notes_on) as notes_on,
       count(*) filter (where exists (select 1 from opens o where o.user_id = i.user_id and o.day >= (i.at at time zone 'utc')::date + 1)) as came_back,
       count(*) filter (where exists (select 1 from opens o where o.user_id = i.user_id and o.day >= (i.at at time zone 'utc')::date + 7)) as back_after_7d
from inst i
left join public.profiles p on p.user_id = i.user_id
left join analytics.tz_country c on c.tz = p.city->>'tz'
group by 1, 2, 3, 4, 5, 6, 7
order by 1 desc, installs desc;

-- Daily note: notes sent and opened per day (UTC). An open is a tap on the note that opened the app.
create or replace view analytics.note_open_rate as
with s as (
  select day, sum(sent) as sent, sum(failed) as failed, sum(gone) as gone, sum(no_reading) as no_reading,
         sum(sent) filter (where platform = 'android') as sent_android,
         sum(sent) filter (where platform = 'ios') as sent_ios
  from public.note_stats group by day
), t as (
  select (at at time zone 'utc')::date as day, count(*) as taps
  from public.engine_events where kind = 'note_tap' group by 1
)
select s.day, s.sent, s.sent_android, s.sent_ios, s.failed, s.gone, s.no_reading,
       coalesce(t.taps, 0) as opened,
       round(100.0 * coalesce(t.taps, 0) / nullif(s.sent, 0), 1) as open_pct
from s left join t on t.day = s.day
order by s.day desc;

-- Countries: people with a profile, opened in the last 7 days, daily note on. Country comes from the
-- city they chose (its time zone), not from the phone or the network.
create or replace view analytics.countries as
with active as (
  select distinct user_id from public.engine_events
  where kind in ('open', 'note_tap') and at > now() - interval '7 days'
)
select coalesce(c.country, '(unknown zone)') as country,
       count(*) as people,
       count(*) filter (where a.user_id is not null) as opened_last_7_days,
       count(*) filter (where p.notes_on) as notes_on
from public.profiles p
left join analytics.tz_country c on c.tz = p.city->>'tz'
left join active a on a.user_id = p.user_id
where p.consent_at is not null
group by 1 order by people desc;

revoke all on schema analytics from public, anon, authenticated;
grant usage on schema analytics to service_role;
grant select on all tables in schema analytics to service_role;
