-- Sitara engine schedules (step 5). Run after 0004_engine.sql. Run ONLY after the Edge Functions refresh, nightly and collect are
-- deployed and the secrets are set (docs/ENGINE.md section 11, step 5). Safe to run more than once.
--
-- Before running: in the SQL Editor run these two lines once, with your own values (never commit them):
--   select vault.create_secret('https://kjnpvzagetqrtottsiql.supabase.co', 'project_url');
--   select vault.create_secret('<the same CRON_SECRET you set for the Edge Functions>', 'cron_secret');

create extension if not exists pg_cron;
create extension if not exists pg_net;

-- nightly: 5 minutes past every hour (every time zone reaches 6pm at one of these).
select cron.unschedule('sitara-nightly') where exists (select 1 from cron.job where jobname = 'sitara-nightly');
select cron.schedule('sitara-nightly', '5 * * * *', $$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets where name = 'project_url') || '/functions/v1/nightly',
    headers := jsonb_build_object('Content-Type', 'application/json',
      'x-cron-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'cron_secret')),
    body := '{}'::jsonb, timeout_milliseconds := 120000);
$$);

-- collect: every 15 minutes.
select cron.unschedule('sitara-collect') where exists (select 1 from cron.job where jobname = 'sitara-collect');
select cron.schedule('sitara-collect', '*/15 * * * *', $$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets where name = 'project_url') || '/functions/v1/collect',
    headers := jsonb_build_object('Content-Type', 'application/json',
      'x-cron-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'cron_secret')),
    body := '{}'::jsonb, timeout_milliseconds := 120000);
$$);
