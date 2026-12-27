-- Inviting a friend, or a player found by the username, into the team inside the
-- app. The link stays for those without an account. Contract is verified by supabase/sql_checks/team_invitations_checks.sql.
-- See docs/core_logic/teams.md.
--
-- Clients have no privilege on the table, except that the invited user may see
-- the ids: Realtime signals a new invitation with them. Everything else is given
-- by the functions.

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('team_invite_again_days', 7, 0, 365, 'Csapat: ennyi nappal az elutasítás után hívható meg újra ugyanaz a játékos'),
  ('team_invitation_days', 30, 1, 365, 'Csapat: ennyi napig él a megválaszolatlan meghívás'),
  ('team_stranger_invites_per_day', 10, 0, 50, 'Csapat: ennyi nem barátot hívhat meg valaki egy nap alatt');

create table public.team_invitations (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams (id) on delete cascade,
  inviter_id uuid not null references public.profiles (id) on delete cascade,
  invitee_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  -- Kept for a while, so that a refusal is not followed by the next invitation.
  declined_at timestamptz,
  constraint team_invitations_not_own check (inviter_id <> invitee_id),
  constraint team_invitations_once unique (team_id, invitee_id)
);

create index team_invitations_invitee_idx on public.team_invitations (invitee_id);
create index team_invitations_inviter_idx on public.team_invitations (inviter_id);

alter table public.team_invitations enable row level security;
revoke all on table public.team_invitations from public, anon, authenticated, service_role;
grant select (id, invitee_id) on table public.team_invitations to authenticated;

create policy "Team invitations signal to the invited"
  on public.team_invitations
  for select
  to authenticated
  using (invitee_id = (select auth.uid()));

alter publication supabase_realtime add table public.team_invitations;

-- ---------------------------------------------------------------------------
-- What an invitation is worth
-- ---------------------------------------------------------------------------

-- Whether the member may call the user into the team: nobody in a blocked pair
-- with a member, and whoever was removed only by the captain. The same rules as
-- for the link in find_team_invite().
create function public.can_invite_to_team(p_member public.team_members, p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_member.left_at is null
     and p_member.user_id <> p_user_id
     and exists (select 1 from public.profiles p where p.id = p_user_id)
     and not exists (
       select 1
         from public.team_members m
         join public.blocks b
           on (b.blocker_id = m.user_id and b.blocked_id = p_user_id)
           or (b.blocker_id = p_user_id and b.blocked_id = m.user_id)
        where m.team_id = p_member.team_id and m.left_at is null)
     and (p_member.is_captain or not exists (
       select 1 from public.team_members m
        where m.team_id = p_member.team_id and m.user_id = p_user_id and m.was_removed));
$$;

-- The invitations the user can still answer. One whose inviter may not invite any
-- more is not among them.
create function public.open_team_invitations(p_user_id uuid)
returns setof public.team_invitations
language sql
stable
security definer
set search_path = ''
as $$
  select i.*
    from public.team_invitations i
    join public.team_members inviter
      on inviter.team_id = i.team_id and inviter.user_id = i.inviter_id and inviter.left_at is null
   where i.invitee_id = p_user_id
     and i.declined_at is null
     and i.created_at > now() - make_interval(days => public.app_setting('team_invitation_days'))
     and public.can_invite_to_team(inviter, p_user_id)
     and not exists (
       select 1 from public.team_members m
        where m.team_id = i.team_id and m.user_id = p_user_id and m.left_at is null);
$$;

-- How a user stands with the team of the member: member, unavailable, invited or
-- free. Whether the user is in another team is not told, and neither is a refusal:
-- it looks like an invitation without an answer. It counts for the whole team, and
-- for the inviter in any later team too.
create function public.team_invite_state(p_member public.team_members, p_user_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when exists (
      select 1 from public.team_members m
       where m.team_id = p_member.team_id and m.user_id = p_user_id and m.left_at is null) then 'member'
    when not public.can_invite_to_team(p_member, p_user_id) then 'unavailable'
    when exists (
      select 1 from public.team_invitations i
       where i.invitee_id = p_user_id
         and (i.team_id = p_member.team_id or i.inviter_id = p_member.user_id)
         and i.declined_at > now() - make_interval(days => public.app_setting('team_invite_again_days')))
      or exists (
      select 1 from public.open_team_invitations(p_user_id) i where i.team_id = p_member.team_id) then 'invited'
    else 'free' end;
$$;

-- ---------------------------------------------------------------------------
-- Inviting
-- ---------------------------------------------------------------------------

create function public.is_friend_of(p_a uuid, p_b uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.friends f
     where f.status = 'accepted'
       and ((f.user_id = p_a and f.friend_id = p_b) or (f.user_id = p_b and f.friend_id = p_a)));
$$;

-- Whom the caller can invite, with the state above: the friends by name, or with
-- p_search at most 20 of all players whose username contains it. Nothing without
-- a team or for a single character.
create function public.list_team_invitees(p_search text default null)
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_me public.team_members;
  v_search text := lower(btrim(p_search));
begin
  select * into v_me
    from public.team_members where user_id = public.team_caller() and left_at is null;
  if v_me.id is null or length(v_search) < 2 then
    return;
  end if;
  return query
    select jsonb_build_object(
             'user_id', p.id,
             'nickname', p.nickname,
             'avatar_key', p.avatar_key,
             'state', public.team_invite_state(v_me, p.id))
      from (
        select p.id, p.nickname, p.avatar_key
          from public.public_profiles p
         where p.id <> v_me.user_id
           and case when v_search is null then public.is_friend_of(v_me.user_id, p.id)
                    else strpos(lower(p.nickname), v_search) > 0 end
         -- The exact name first, then those that start with it.
         order by lower(p.nickname) = v_search desc, strpos(lower(p.nickname), v_search) = 1 desc,
                  lower(p.nickname), p.id
         limit case when v_search is null then null else 20 end) p
     order by lower(p.nickname) = v_search desc, strpos(lower(p.nickname), v_search) = 1 desc,
              lower(p.nickname), p.id;
end;
$$;

-- Returns {"status": "invited"}, also when somebody of the team did it before, or
-- {"status": "rejected", "reason": ...} with no_team, member, unavailable, full
-- or rate_limited.
create function public.invite_to_team(p_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- Locks the team, so nobody else of it invites at the same time.
  v_me public.team_members := public.lock_own_membership();
  v_state text;
  v_strangers integer := public.app_setting('team_stranger_invites_per_day');
begin
  if v_me.id is null then
    return jsonb_build_object('status', 'rejected', 'reason', 'no_team');
  end if;
  v_state := public.team_invite_state(v_me, p_user_id);
  if v_state = 'invited' then
    return jsonb_build_object('status', 'invited');
  elsif v_state <> 'free' then
    return jsonb_build_object('status', 'rejected', 'reason', v_state);
  end if;
  if (select count(*) from public.team_members where team_id = v_me.team_id and left_at is null)
       >= public.app_setting('team_max_members') then
    return jsonb_build_object('status', 'rejected', 'reason', 'full');
  end if;
  if not public.consume_bonus_rpc_token(v_me.user_id, 'invite_to_team', 86400, 50)
     or (not public.is_friend_of(v_me.user_id, p_user_id)
         and (v_strangers = 0
              or not public.consume_bonus_rpc_token(v_me.user_id, 'invite_stranger_to_team', 86400, v_strangers))) then
    return jsonb_build_object('status', 'rejected', 'reason', 'rate_limited');
  end if;
  -- An earlier one, declined long ago or not valid any more, starts again.
  insert into public.team_invitations as i (team_id, inviter_id, invitee_id)
  values (v_me.team_id, v_me.user_id, p_user_id)
  on conflict (team_id, invitee_id) do update
    set inviter_id = excluded.inviter_id, created_at = now(), declined_at = null;
  return jsonb_build_object('status', 'invited');
end;
$$;

-- ---------------------------------------------------------------------------
-- Answering
-- ---------------------------------------------------------------------------

-- What the caller can answer, the newest first.
create function public.list_team_invitations()
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_caller();
begin
  return query
    select jsonb_build_object(
             'id', i.id,
             'created_at', i.created_at,
             'user_id', p.id,
             'nickname', p.nickname,
             'avatar_key', p.avatar_key,
             'team_name', t.name,
             'member_count', (select count(*) from public.team_members m
                               where m.team_id = t.id and m.left_at is null),
             'max_members', public.app_setting('team_max_members'))
      from public.open_team_invitations(v_user_id) i
      join public.teams t on t.id = i.team_id
      join public.public_profiles p on p.id = i.inviter_id
     order by i.created_at desc, i.id;
end;
$$;

-- Returns joined, declined, in_team (of another one), full or invalid. After
-- in_team and full the invitation can still be answered later.
create function public.answer_team_invitation(p_invitation_id uuid, p_accept boolean)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_caller();
  v_team_id uuid;
begin
  if p_accept is null then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  -- In the same order as in join_team_by_code().
  perform pg_advisory_xact_lock(hashtext('team_member'), hashtext(v_user_id::text));
  perform 1 from public.teams
   where id = (select team_id from public.team_invitations
                where id = p_invitation_id and invitee_id = v_user_id)
     and closed_at is null
     for update;
  select team_id into v_team_id
    from public.open_team_invitations(v_user_id) where id = p_invitation_id;
  if v_team_id is null then
    return 'invalid';
  end if;
  if not p_accept then
    update public.team_invitations set declined_at = now() where id = p_invitation_id;
    return 'declined';
  end if;
  if exists (select 1 from public.team_members where user_id = v_user_id and left_at is null) then
    return 'in_team';
  end if;
  if (select count(*) from public.team_members where team_id = v_team_id and left_at is null)
       >= public.app_setting('team_max_members') then
    return 'full';
  end if;
  insert into public.team_members (team_id, user_id) values (v_team_id, v_user_id);
  return 'joined';
end;
$$;

-- Whoever joins a team has chosen: what was not answered yet goes. Whoever leaves
-- takes the own invitations along, but a refusal still counts.
create function public.tidy_team_invitations()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.left_at is null then
    delete from public.team_invitations where invitee_id = new.user_id and declined_at is null;
  else
    delete from public.team_invitations
     where team_id = new.team_id and inviter_id = new.user_id and declined_at is null;
  end if;
  return null;
end;
$$;

create trigger team_members_tidy_invitations
  after insert or update of left_at on public.team_members
  for each row execute function public.tidy_team_invitations();

-- What nobody can answer any more and does not hold back a new one.
create function public.delete_old_team_invitations()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.team_invitations
   where declined_at <= now() - make_interval(days => public.app_setting('team_invite_again_days'))
      or (declined_at is null
          and created_at <= now() - make_interval(days => public.app_setting('team_invitation_days')));
$$;

-- ---------------------------------------------------------------------------
-- Privileges and schedule
-- ---------------------------------------------------------------------------
revoke all on function
  public.can_invite_to_team(public.team_members, uuid),
  public.open_team_invitations(uuid),
  public.team_invite_state(public.team_members, uuid),
  public.list_team_invitees(text),
  public.invite_to_team(uuid),
  public.list_team_invitations(),
  public.answer_team_invitation(uuid, boolean),
  public.is_friend_of(uuid, uuid),
  public.tidy_team_invitations(),
  public.delete_old_team_invitations()
  from public, anon, authenticated, service_role;
grant execute on function
  public.list_team_invitees(text),
  public.invite_to_team(uuid),
  public.list_team_invitations(),
  public.answer_team_invitation(uuid, boolean)
  to authenticated;

select cron.schedule('delete-old-team-invitations', '33 3 * * *', 'select public.delete_old_team_invitations()');
