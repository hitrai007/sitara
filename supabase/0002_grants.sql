-- Sitara friend loop, part 2 (3 Dec 2026). Paste into Supabase: SQL Editor, New query, Run.
-- Safe to run more than once.
--
-- This project does not give signed-in users access to new tables by default, so 0001 alone
-- left the app with "permission denied". These grants open only what the row-level security
-- policies in 0001 already allow: each user still sees only their own invites and links.

grant select, insert, delete on public.invites to authenticated;
grant select, delete on public.friend_links to authenticated;
