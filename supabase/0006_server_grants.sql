-- Sitara engine, step 5: give the server role access to the engine tables.
-- Run in the Supabase SQL Editor after 0004_engine.sql. Order relative to 0005 does not matter.
--
-- Why: this project grants nothing to any role on new tables by default (0002 needed grants for
-- the same reason). 0004 granted the app's signed-in users, but not service_role, which the
-- refresh, nightly and collect functions use. Without this, every server call fails with
-- "permission denied for table profiles".
--
-- Safe: the service_role key lives only in Supabase function secrets, never in the app, so this
-- does not widen what the app can do. Running it twice is harmless.

grant select, insert, update, delete on public.profiles       to service_role;
grant select, insert, update, delete on public.readings       to service_role;
grant select, insert, update, delete on public.reading_memory to service_role;
grant select, insert, update, delete on public.engine_runs    to service_role;
grant select, insert, update, delete on public.alerts_sent    to service_role;
grant usage, select on sequence public.engine_runs_id_seq     to service_role;
