-- Sitara friend loop (v0.7.0). Paste into Supabase: SQL Editor, New query, Run.
-- Safe to run more than once.
--
-- What leaves a phone, and when:
--   invites:      created when you tap "Ask <name>". Holds YOUR name and birth details, so the
--                 friend can see your shared hours once they join. Never the friend's details.
--   friend_links: created only when the friend says yes to "Share your easy hours with <you>?".
--                 Holds THEIR name and birth details, for you.
-- Each user can read only rows they are part of. Codes are random, and an invite can only be read
-- or accepted through the two functions below, never listed.

create table if not exists public.invites (
  code text primary key,
  inviter uuid not null default auth.uid() references auth.users (id) on delete cascade,
  inviter_name text not null,
  inviter_details jsonb not null,
  created_at timestamptz not null default now()
);

create table if not exists public.friend_links (
  code text primary key references public.invites (code) on delete cascade,
  inviter uuid not null references auth.users (id) on delete cascade,
  invitee uuid not null references auth.users (id) on delete cascade,
  invitee_name text not null,
  invitee_details jsonb not null,
  joined_at timestamptz not null default now()
);

-- Table access for signed-in users; the policies below still limit them to their own rows.
grant select, insert, delete on public.invites to authenticated;
grant select, delete on public.friend_links to authenticated;

alter table public.invites enable row level security;
alter table public.friend_links enable row level security;

drop policy if exists "inviter creates own invites" on public.invites;
create policy "inviter creates own invites" on public.invites
  for insert to authenticated with check (inviter = auth.uid());

drop policy if exists "inviter reads own invites" on public.invites;
create policy "inviter reads own invites" on public.invites
  for select to authenticated using (inviter = auth.uid());

drop policy if exists "inviter deletes own invites" on public.invites;
create policy "inviter deletes own invites" on public.invites
  for delete to authenticated using (inviter = auth.uid());

drop policy if exists "both sides read their link" on public.friend_links;
create policy "both sides read their link" on public.friend_links
  for select to authenticated using (inviter = auth.uid() or invitee = auth.uid());

drop policy if exists "either side removes their link" on public.friend_links;
create policy "either side removes their link" on public.friend_links
  for delete to authenticated using (inviter = auth.uid() or invitee = auth.uid());

-- The friend opens an invite by its code: returns only the inviter's name and details.
create or replace function public.get_invite(p_code text)
returns table (inviter_name text, inviter_details jsonb)
language sql security definer set search_path = public as $$
  select i.inviter_name, i.inviter_details from public.invites i where i.code = p_code;
$$;

-- The friend says yes: records the link once, with their own details.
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
  return true;
end;
$$;

revoke all on function public.get_invite(text) from public, anon;
revoke all on function public.accept_invite(text, text, jsonb) from public, anon;
grant execute on function public.get_invite(text) to authenticated;
grant execute on function public.accept_invite(text, text, jsonb) to authenticated;
