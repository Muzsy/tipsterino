-- Teams of friends: founding, membership, team invites. Hidden until teams_enabled
-- is switched on. Contract is verified by supabase/sql_checks/teams_checks.sql.
-- See docs/core_logic/teams.md.
--
-- Clients have no privilege on the tables. A member is named by the id of the
-- membership, so a blocked user can be shown and removed without their identity.

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('teams_enabled', 0, 0, 1, 'Csapatok: 1 = bekapcsolva, 0 = mindenki elől elrejtve'),
  ('team_max_members', 10, 3, 50, 'Csapat: legtöbb tag'),
  ('team_idle_days', 14, 1, 365, 'Csapat: ennyi nap tétlenség után pihen a tag, és kap új kapitányt a csapat');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
create table public.teams (
  id uuid primary key default gen_random_uuid(),
  -- Chosen by the members, so it goes when the team ends.
  name text check (name = btrim(name) and char_length(name) between 3 and 30),
  created_at timestamptz not null default now(),
  closed_at timestamptz,
  constraint teams_name_until_closed check ((name is null) = (closed_at is not null))
);

comment on table public.teams is
  'A team without members is closed, not deleted: it stays in the matches of its opponents.';

-- One row per stay. Leaving does not delete it, so earlier weeks stay as they were.
create table public.team_members (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  is_captain boolean not null default false,
  joined_at timestamptz not null default now(),
  left_at timestamptz,
  -- The captain sent the member away. Only the captain's own link leads back.
  was_removed boolean not null default false,
  constraint team_members_past check (left_at is not null or not was_removed),
  constraint team_members_captain check (left_at is null or not is_captain)
);

create unique index team_members_one_team_ux on public.team_members (user_id)
  where left_at is null;
create unique index team_members_one_captain_ux on public.team_members (team_id)
  where is_captain;
create index team_members_team_idx on public.team_members (team_id);
create index team_members_user_idx on public.team_members (user_id);

alter table public.teams enable row level security;
alter table public.team_members enable row level security;
revoke all on table public.teams, public.team_members
  from public, anon, authenticated, service_role;

-- Every member has an own code, so the page of the link can tell who invites.
alter table public.invites
  drop constraint invites_kind_check,
  add constraint invites_kind_check check (kind in ('friend', 'team')),
  add column team_id uuid references public.teams (id) on delete cascade,
  add constraint invites_team check ((kind = 'team') = (team_id is not null));

create index invites_team_idx on public.invites (team_id) where team_id is not null;

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

-- The signed-in caller. Raises while teams are switched off.
create function public.team_caller()
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.app_setting('teams_enabled') = 0 then
    raise exception 'teams_disabled' using errcode = '55000';
  end if;
  return auth.uid();
end;
$$;

-- When the user last did something in the game. Signing in is not recorded.
create function public.last_active_at(p_user_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(
    (select max(created_at) from public.tickets where user_id = p_user_id),
    (select max(created_at) from public.reward_grants where user_id = p_user_id),
    (select max(submitted_at) from public.challenge_tips where user_id = p_user_id),
    (select max(joined_at) from public.team_members where user_id = p_user_id));
$$;

create function public.team_idle_limit()
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select now() - make_interval(days => public.app_setting('team_idle_days'));
$$;

create function public.add_team_event(p_user_id uuid, p_code text, p_team_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.user_events (user_id, type, code, payload)
  select p_user_id, 'team', p_code, jsonb_build_object('team_id', t.id, 'team_name', t.name)
    from public.teams t where t.id = p_team_id;
$$;

-- Who takes over: the member active most recently, then the longest in the team.
create function public.next_captain(p_team_id uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select m.id
    from public.team_members m
   where m.team_id = p_team_id and m.left_at is null and not m.is_captain
   order by public.last_active_at(m.user_id) desc, m.joined_at, m.id
   limit 1;
$$;

create function public.make_captain(p_member_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_member public.team_members;
begin
  select * into v_member from public.team_members where id = p_member_id;
  -- Two statements, because the unique index is checked row by row.
  update public.team_members set is_captain = false
   where team_id = v_member.team_id and is_captain;
  update public.team_members set is_captain = true where id = p_member_id;
  perform public.add_team_event(v_member.user_id, 'captain', v_member.team_id);
end;
$$;

-- After somebody is gone: the last one closes the team, a captain is replaced.
create function public.tidy_team(p_team_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_next uuid;
begin
  if not exists (select 1 from public.team_members where team_id = p_team_id and left_at is null) then
    update public.teams set name = null, closed_at = now()
     where id = p_team_id and closed_at is null;
    delete from public.invites where team_id = p_team_id;
  elsif not exists (select 1 from public.team_members where team_id = p_team_id and is_captain) then
    v_next := public.next_captain(p_team_id);
    perform public.make_captain(v_next);
  end if;
end;
$$;

create function public.tidy_team_of_deleted_member()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.left_at is null then
    perform public.tidy_team(old.team_id);
  end if;
  return null;
end;
$$;

create trigger team_members_deleted
  after delete on public.team_members
  for each row execute function public.tidy_team_of_deleted_member();

create function public.end_membership(p_member public.team_members, p_removed boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.team_members
     set left_at = now(), is_captain = false, was_removed = p_removed
   where id = p_member.id;
  delete from public.invites
   where user_id = p_member.user_id and kind = 'team' and team_id = p_member.team_id;
  perform public.tidy_team(p_member.team_id);
end;
$$;

-- ---------------------------------------------------------------------------
-- Reading
-- ---------------------------------------------------------------------------

-- The team as one of its members sees it. A member in a blocked pair with the
-- viewer has no user id and name.
create function public.team_to_json(p_team_id uuid, p_viewer uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', t.id,
    'name', t.name,
    'is_captain', me.is_captain,
    'max_members', public.app_setting('team_max_members'),
    'members', (
      select jsonb_agg(
               jsonb_build_object(
                 'member_id', m.id,
                 'user_id', p.id,
                 'nickname', p.nickname,
                 'avatar_key', p.avatar_key,
                 'is_me', m.id = me.id,
                 'is_captain', m.is_captain,
                 'is_resting', public.last_active_at(m.user_id) < public.team_idle_limit())
               order by m.is_captain desc, m.joined_at, m.id)
        from public.team_members m
        -- The view leaves out blocked pairs.
        left join public.public_profiles p on p.id = m.user_id
       where m.team_id = t.id and m.left_at is null)
  )
  from public.teams t
  join public.team_members me
    on me.team_id = t.id and me.user_id = p_viewer and me.left_at is null
  where t.id = p_team_id;
$$;

-- The caller's team, null without one.
create function public.get_team()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_caller();
begin
  return (select public.team_to_json(m.team_id, v_user_id)
            from public.team_members m
           where m.user_id = v_user_id and m.left_at is null);
end;
$$;

-- ---------------------------------------------------------------------------
-- Founding, joining, leaving
-- ---------------------------------------------------------------------------
create function public.is_valid_team_name(p_name text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select coalesce(char_length(btrim(p_name)) between 3 and 30
                  and p_name !~ '[[:cntrl:]]', false);
$$;

-- Returns {"status": "created", "team": {...}} or {"status": "rejected",
-- "reason": ...} with invalid_name, in_team or rate_limited.
create function public.create_team(p_name text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_caller();
  v_team_id uuid;
begin
  if not public.is_valid_team_name(p_name) then
    return jsonb_build_object('status', 'rejected', 'reason', 'invalid_name');
  end if;
  perform pg_advisory_xact_lock(hashtext('team_member'), hashtext(v_user_id::text));
  if exists (select 1 from public.team_members where user_id = v_user_id and left_at is null) then
    return jsonb_build_object('status', 'rejected', 'reason', 'in_team');
  end if;
  if not public.consume_bonus_rpc_token(v_user_id, 'create_team', 86400, 5) then
    return jsonb_build_object('status', 'rejected', 'reason', 'rate_limited');
  end if;
  insert into public.teams (name) values (btrim(p_name)) returning id into v_team_id;
  insert into public.team_members (team_id, user_id, is_captain) values (v_team_id, v_user_id, true);
  return jsonb_build_object('status', 'created', 'team', public.team_to_json(v_team_id, v_user_id));
end;
$$;

-- The usable team invite behind a code for the given user, or for a guest (null).
-- Nothing when the user may not know about the team: a block between the user and
-- any member, or an earlier removal.
create function public.find_team_invite(p_code text, p_user_id uuid)
returns public.invites
language sql
stable
security definer
set search_path = ''
as $$
  select i
    from public.invites i
    join public.team_members inviter
      on inviter.team_id = i.team_id and inviter.user_id = i.user_id and inviter.left_at is null
   where i.code = lower(btrim(p_code))
     and i.kind = 'team'
     and public.app_setting('teams_enabled') = 1
     and not exists (
       select 1
         from public.team_members m
         join public.blocks b
           on (b.blocker_id = m.user_id and b.blocked_id = p_user_id)
           or (b.blocker_id = p_user_id and b.blocked_id = m.user_id)
        where m.team_id = i.team_id and m.left_at is null)
     and (inviter.is_captain or not exists (
       select 1 from public.team_members m
        where m.team_id = i.team_id and m.user_id = p_user_id and m.was_removed));
$$;

-- Returns joined, member (of this team already), in_team (of another one), full
-- or invalid.
create function public.join_team_by_code(p_code text, p_user_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_team_id uuid;
  v_current uuid;
begin
  v_team_id := (public.find_team_invite(p_code, p_user_id)).team_id;
  if v_team_id is null then
    return 'invalid';
  end if;
  perform pg_advisory_xact_lock(hashtext('team_member'), hashtext(p_user_id::text));
  select team_id into v_current
    from public.team_members where user_id = p_user_id and left_at is null;
  if v_current is not null then
    return case when v_current = v_team_id then 'member' else 'in_team' end;
  end if;
  -- One at a time per team, so it never gets too many members.
  perform 1 from public.teams where id = v_team_id and closed_at is null for update;
  if not found or (public.find_team_invite(p_code, p_user_id)).team_id is null then
    return 'invalid';
  end if;
  if (select count(*) from public.team_members where team_id = v_team_id and left_at is null)
       >= public.app_setting('team_max_members') then
    return 'full';
  end if;
  insert into public.team_members (team_id, user_id) values (v_team_id, p_user_id);
  return 'joined';
end;
$$;

-- Returns {"status": ...} with the values of join_team_by_code(), or rate_limited.
create function public.join_team(p_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_caller();
begin
  -- The same limit as for friend invites: both guess the same codes.
  if not public.consume_bonus_rpc_token(v_user_id, 'redeem_invite', 3600, 20) then
    return jsonb_build_object('status', 'rate_limited');
  end if;
  return jsonb_build_object('status', public.join_team_by_code(p_code, v_user_id));
end;
$$;

-- The caller's membership with the team locked, so that two changes of the same
-- team wait for each other.
create function public.lock_own_membership()
returns public.team_members
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_caller();
  v_member public.team_members;
begin
  perform 1 from public.teams
   where id = (select team_id from public.team_members where user_id = v_user_id and left_at is null)
     for update;
  select * into v_member from public.team_members where user_id = v_user_id and left_at is null;
  return v_member;
end;
$$;

-- Returns whether the caller was in a team.
create function public.leave_team()
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_me public.team_members := public.lock_own_membership();
begin
  if v_me.id is null then
    return false;
  end if;
  perform public.end_membership(v_me, false);
  return true;
end;
$$;

-- ---------------------------------------------------------------------------
-- The captain's rights. Each returns whether it was done.
-- ---------------------------------------------------------------------------
create function public.rename_team(p_name text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_me public.team_members := public.lock_own_membership();
begin
  if v_me.is_captain is not true or not public.is_valid_team_name(p_name) then
    return false;
  end if;
  update public.teams set name = btrim(p_name) where id = v_me.team_id;
  return true;
end;
$$;

create function public.remove_team_member(p_member_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_me public.team_members := public.lock_own_membership();
  v_member public.team_members;
begin
  select * into v_member from public.team_members
   where id = p_member_id and team_id = v_me.team_id and left_at is null and id <> v_me.id;
  if v_me.is_captain is not true or v_member.id is null then
    return false;
  end if;
  perform public.end_membership(v_member, true);
  perform public.add_team_event(v_member.user_id, 'removed', v_member.team_id);
  return true;
end;
$$;

create function public.hand_over_team(p_member_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_me public.team_members := public.lock_own_membership();
begin
  if v_me.is_captain is not true or not exists (
    select 1 from public.team_members
     where id = p_member_id and team_id = v_me.team_id and left_at is null and id <> v_me.id
  ) then
    return false;
  end if;
  perform public.make_captain(p_member_id);
  return true;
end;
$$;

-- For a link that got into the wrong hands: every link to the team stops working.
create function public.reset_team_invites()
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_me public.team_members := public.lock_own_membership();
begin
  if v_me.is_captain is not true then
    return false;
  end if;
  delete from public.invites where team_id = v_me.team_id;
  return true;
end;
$$;

-- The caller's code for the team, created at the first call. Null without a team.
create function public.get_team_invite_code()
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_me public.team_members := public.lock_own_membership();
begin
  if v_me.id is null then
    return null;
  end if;
  insert into public.invites (code, kind, user_id, team_id)
  values (public.new_invite_code(), 'team', v_me.user_id, v_me.team_id)
  on conflict (user_id, kind) do nothing;
  return (select code from public.invites where user_id = v_me.user_id and kind = 'team');
end;
$$;

-- ---------------------------------------------------------------------------
-- A captain who disappeared
-- ---------------------------------------------------------------------------

-- Only an active member takes over; a team where everybody rests stays as it is.
create function public.replace_idle_captains()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_captain public.team_members;
  v_next uuid;
  v_count integer := 0;
begin
  if public.app_setting('teams_enabled') = 0 then
    return 0;
  end if;
  for v_captain in
    select * from public.team_members m
     where m.is_captain and public.last_active_at(m.user_id) < public.team_idle_limit()
  loop
    perform 1 from public.teams where id = v_captain.team_id for update;
    v_next := public.next_captain(v_captain.team_id);
    if exists (select 1 from public.team_members where id = v_captain.id and is_captain)
       and exists (select 1 from public.team_members
                    where id = v_next and public.last_active_at(user_id) >= public.team_idle_limit()) then
      perform public.make_captain(v_next);
      v_count := v_count + 1;
    end if;
  end loop;
  return v_count;
end;
$$;

-- ---------------------------------------------------------------------------
-- The page of the link and the registration: team codes too
-- ---------------------------------------------------------------------------

-- A team code also gives the name of the team and the number of its members.
create or replace function public.get_invite(p_code text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('kind', i.kind, 'nickname', p.nickname, 'avatar_key', p.avatar_key)
         || case when i.kind = 'team' then (
              select jsonb_build_object(
                       'team_name', t.name,
                       'member_count', (select count(*) from public.team_members m
                                         where m.team_id = t.id and m.left_at is null),
                       'max_members', public.app_setting('team_max_members'))
                from public.teams t where t.id = i.team_id)
            else '{}'::jsonb end
    from public.invites i
    join public.public_profiles p on p.id = i.user_id
   where i.code = lower(btrim(p_code))
     and (i.kind = 'friend' or (public.find_team_invite(p_code, auth.uid())).code is not null);
$$;

-- Whatever is wrong with the code, the registration goes on. A team code leads
-- into the team, a friend code to a friend request.
create or replace function public.redeem_invite_on_confirmation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_code text := new.raw_user_meta_data ->> 'invite_code';
begin
  if public.join_team_by_code(v_code, new.id) = 'invalid' then
    perform public.request_from_inviter(v_code, new.id);
  end if;
  return null;
exception when others then
  raise warning 'the invite of % was not redeemed: % (%)', new.id, sqlerrm, sqlstate;
  return null;
end;
$$;

-- ---------------------------------------------------------------------------
-- Privileges and schedule
-- ---------------------------------------------------------------------------
revoke all on function
  public.team_caller(),
  public.last_active_at(uuid),
  public.team_idle_limit(),
  public.add_team_event(uuid, text, uuid),
  public.next_captain(uuid),
  public.make_captain(uuid),
  public.tidy_team(uuid),
  public.tidy_team_of_deleted_member(),
  public.end_membership(public.team_members, boolean),
  public.team_to_json(uuid, uuid),
  public.get_team(),
  public.is_valid_team_name(text),
  public.create_team(text),
  public.find_team_invite(text, uuid),
  public.join_team_by_code(text, uuid),
  public.join_team(text),
  public.lock_own_membership(),
  public.leave_team(),
  public.rename_team(text),
  public.remove_team_member(uuid),
  public.hand_over_team(uuid),
  public.reset_team_invites(),
  public.get_team_invite_code(),
  public.replace_idle_captains()
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_team(),
  public.create_team(text),
  public.join_team(text),
  public.leave_team(),
  public.rename_team(text),
  public.remove_team_member(uuid),
  public.hand_over_team(uuid),
  public.reset_team_invites(),
  public.get_team_invite_code()
  to authenticated;

select cron.schedule('replace-idle-captains', '23 3 * * *', 'select public.replace_idle_captains()');
