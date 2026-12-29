-- Teams choose their next weekly opponent from a list. Who has none is paired by
-- the system as before, so there is still one team match a week.
-- Contract is verified by supabase/sql_checks/team_challenges_checks.sql.
-- See docs/core_logic/teams.md.
--
-- Clients have no privilege on the table. Of a stranger team the functions give
-- the name, the crest, the size and the results, never the members.

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('team_challenges_enabled', 0, 0, 1, 'Csapatok kihívása listából: 1 = be, 0 = ki'),
  ('team_open_challenges', 3, 1, 20, 'Csapatkihívás: ennyi válaszra váró kihívása lehet egy csapatnak');

alter table public.teams
  -- The captain can take the team off the list.
  add column is_listed boolean not null default true;

-- Always about the next round: opening one empties the table.
create table public.team_challenges (
  id uuid primary key default gen_random_uuid(),
  challenger_team_id uuid not null references public.teams (id) on delete cascade,
  challenged_team_id uuid not null references public.teams (id) on delete cascade,
  created_at timestamptz not null default now(),
  accepted_at timestamptz,
  -- Kept until the round, so that a refusal is not followed by the next challenge.
  declined_at timestamptz,
  constraint team_challenges_not_own check (challenger_team_id <> challenged_team_id),
  constraint team_challenges_one_answer check (accepted_at is null or declined_at is null),
  constraint team_challenges_once unique (challenger_team_id, challenged_team_id)
);

create index team_challenges_challenged_idx on public.team_challenges (challenged_team_id);

alter table public.team_challenges enable row level security;
revoke all on table public.team_challenges from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- The chat tells what happened
-- ---------------------------------------------------------------------------
-- challenge_sent, challenge_accepted, challenge_declined: what the user did in the
-- name of the team. challenge_received, challenge_agreed: what the other team did;
-- nobody of it is named.
alter table public.team_messages
  add column other_team_id uuid references public.teams (id) on delete cascade,
  drop constraint team_messages_kind_check,
  drop constraint team_messages_user,
  add constraint team_messages_kind_check check (kind in (
    'user', 'joined', 'left', 'round', 'match', 'result',
    'challenge_sent', 'challenge_accepted', 'challenge_declined', 'challenge_received', 'challenge_agreed')),
  add constraint team_messages_user check ((user_id is not null) = (kind in (
    'user', 'joined', 'left', 'challenge_sent', 'challenge_accepted', 'challenge_declined'))),
  add constraint team_messages_other_team check ((other_team_id is not null) = (kind like 'challenge%'));

create index team_messages_other_team_idx on public.team_messages (other_team_id)
  where other_team_id is not null;

-- New: the name of the other team, null once it ended.
create or replace function public.get_team_messages(p_limit integer default 50, p_before bigint default null)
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
             'id', x.id,
             'seq', x.seq,
             'kind', x.kind,
             'created_at', x.created_at,
             'user_id', x.user_id,
             'nickname', p.nickname,
             'avatar_key', p.avatar_key,
             'is_me', coalesce(x.user_id = v_user_id, false),
             'content', x.content,
             'is_deleted', x.deleted_at is not null,
             'data', case
               when x.kind in ('round', 'result') then (
                 select public.team_match_result(m, x.team_id)
                   from public.team_match_sides s
                   join public.team_matches m on m.id = s.match_id
                  where s.round_id = x.round_id and s.team_id = x.team_id)
               when x.kind = 'match' then (
                 select jsonb_build_object(
                          'home_team', f.home_team,
                          'away_team', f.away_team,
                          'home_goals', f.home_goals,
                          'away_goals', f.away_goals,
                          'result', rf.result,
                          'hits', (
                            select coalesce(jsonb_agg(h.nickname order by h.nickname), '[]'::jsonb)
                              from public.team_entries e
                              join public.team_tips t on t.round_id = e.round_id and t.user_id = e.user_id
                              join public.public_profiles h on h.id = e.user_id
                             where e.round_id = x.round_id and e.team_id = x.team_id
                               and t.fixture_id = x.fixture_id and t.outcome = rf.result))
                   from public.team_round_fixtures rf
                   join public.fixtures f on f.id = rf.fixture_id
                  where rf.round_id = x.round_id and rf.fixture_id = x.fixture_id)
               when x.other_team_id is not null then (
                 select jsonb_build_object('team_name', t.name)
                   from public.teams t where t.id = x.other_team_id) end)
      from public.visible_team_messages() x
      left join public.public_profiles p on p.id = x.user_id
     where p_before is null or x.seq < p_before
     order by x.seq desc
     limit least(greatest(coalesce(p_limit, 50), 1), 100);
end;
$$;

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

-- The caller. Raises while the list is switched off.
create function public.team_challenge_caller()
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_caller();
begin
  if public.app_setting('team_challenges_enabled') = 0 then
    raise exception 'team_challenges_disabled' using errcode = '55000';
  end if;
  return v_user_id;
end;
$$;

-- One change at a time, because an agreement touches the challenges of two teams.
-- Always taken before the row of a team.
create function public.lock_team_challenges()
returns void
language sql
security definer
set search_path = ''
as $$
  select pg_advisory_xact_lock(hashtext('team_challenges'));
$$;

create function public.is_big_enough_team(p_team_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select count(*) >= public.app_setting('team_min_tippers')
    from public.team_members where team_id = p_team_id and left_at is null;
$$;

-- The teams that the system pairs: big enough, with an active member.
create function public.pairable_teams()
returns table (team_id uuid)
language sql
stable
security definer
set search_path = ''
as $$
  select m.team_id
    from public.team_members m
   where m.left_at is null
   group by m.team_id
  having count(*) >= public.app_setting('team_min_tippers')
     and bool_or(public.last_active_at(m.user_id) >= public.team_idle_limit());
$$;

-- Whom the team plays next by agreement, or null.
create function public.next_team_opponent(p_team_id uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select case when challenger_team_id = p_team_id then challenged_team_id else challenger_team_id end
    from public.team_challenges
   where accepted_at is not null and p_team_id in (challenger_team_id, challenged_team_id);
$$;

-- When the next round opens at the earliest. Null when it only waits for matches.
create function public.next_team_round_at(p_now timestamptz default now())
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when exists (select 1 from public.team_rounds where week = w.monday::date)
      then (w.monday + interval '8 days 10 hours') at time zone 'Europe/Budapest'
    when p_now < (w.monday + interval '1 day 10 hours') at time zone 'Europe/Budapest'
      then (w.monday + interval '1 day 10 hours') at time zone 'Europe/Budapest' end
    from (select date_trunc('week', p_now at time zone 'Europe/Budapest') as monday) w;
$$;

-- What a stranger may see of a team.
create function public.stranger_team_to_json(p_team_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
           'team_id', t.id,
           'name', t.name,
           'crest', t.crest,
           'member_count', (select count(*) from public.team_members m
                             where m.team_id = t.id and m.left_at is null),
           'won', r.won, 'draw', r.draw, 'lost', r.lost)
    from public.teams t
    cross join lateral (
      select count(*) filter (where w.winner_side = s.side) as won,
             count(*) filter (where w.winner_side is null) as draw,
             count(*) filter (where w.winner_side <> s.side) as lost
        from public.team_match_sides s
        join public.team_matches w on w.id = s.match_id and w.finished_at is not null
       where s.team_id = t.id) r
   where t.id = p_team_id;
$$;

-- To every member, about the other team.
create function public.add_team_challenge_event(p_code text, p_team_id uuid, p_other_team_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.user_events (user_id, type, code, payload)
  select m.user_id, 'team', p_code,
         jsonb_build_object('team_id', t.id, 'team_name', t.name, 'opponent_name', o.name)
    from public.teams t
    join public.teams o on o.id = p_other_team_id
    join public.team_members m on m.team_id = t.id and m.left_at is null
   where t.id = p_team_id;
$$;

-- ---------------------------------------------------------------------------
-- Reading
-- ---------------------------------------------------------------------------

-- The teams the caller's team can challenge, and those it did. First the
-- challenged ones, then the closest size; equal ones in an order that changes
-- with the day. Whoever challenged the caller's team is in get_team_challenges().
create function public.list_challengeable_teams()
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_challenge_caller();
  v_team_id uuid;
  v_size integer;
begin
  select team_id into v_team_id
    from public.team_members where user_id = v_user_id and left_at is null;
  if v_team_id is null or public.next_team_opponent(v_team_id) is not null then
    return;
  end if;
  select count(*) into v_size from public.team_members where team_id = v_team_id and left_at is null;
  return query
    select public.stranger_team_to_json(t.id) || jsonb_build_object('is_challenged', c.id is not null)
      from public.pairable_teams() p
      join public.teams t on t.id = p.team_id
      left join public.team_challenges c
        on c.challenger_team_id = v_team_id and c.challenged_team_id = t.id
     where t.id <> v_team_id
       and (t.is_listed or c.id is not null)
       and c.declined_at is null
       and public.next_team_opponent(t.id) is null
       and not exists (select 1 from public.team_challenges o
                        where o.challenger_team_id = t.id and o.challenged_team_id = v_team_id)
     order by c.id is null,
              abs((select count(*) from public.team_members m where m.team_id = t.id and m.left_at is null) - v_size),
              md5(t.id::text || current_date::text)
     limit 50;
end;
$$;

-- Where the caller's team stands with its next opponent. Null without a team.
create function public.get_team_challenges()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_challenge_caller();
  v_team_id uuid;
begin
  select team_id into v_team_id
    from public.team_members where user_id = v_user_id and left_at is null;
  if v_team_id is null then
    return null;
  end if;
  return jsonb_build_object(
    'is_listed', (select is_listed from public.teams where id = v_team_id),
    'is_big_enough', public.is_big_enough_team(v_team_id),
    'min_members', public.app_setting('team_min_tippers'),
    'max_open', public.app_setting('team_open_challenges'),
    'opens_at', public.next_team_round_at(),
    'opponent', public.stranger_team_to_json(public.next_team_opponent(v_team_id)),
    'received', (
      select coalesce(jsonb_agg(
               public.stranger_team_to_json(c.challenger_team_id) || jsonb_build_object('id', c.id)
               order by c.created_at, c.id), '[]'::jsonb)
        from public.team_challenges c
       where c.challenged_team_id = v_team_id
         and c.accepted_at is null and c.declined_at is null));
end;
$$;

-- ---------------------------------------------------------------------------
-- Challenging and answering. Any member may do it for the team.
-- ---------------------------------------------------------------------------

-- An agreement ends every other open challenge of the two teams.
create function public.agree_on_team_match(p_challenge_id uuid, p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_challenge public.team_challenges;
begin
  update public.team_challenges set accepted_at = now()
   where id = p_challenge_id returning * into v_challenge;
  delete from public.team_challenges c
   where c.accepted_at is null and c.declined_at is null
     and (c.challenger_team_id in (v_challenge.challenger_team_id, v_challenge.challenged_team_id)
          or c.challenged_team_id in (v_challenge.challenger_team_id, v_challenge.challenged_team_id));
  insert into public.team_messages (team_id, kind, user_id, other_team_id) values
    (v_challenge.challenged_team_id, 'challenge_accepted', p_user_id, v_challenge.challenger_team_id),
    (v_challenge.challenger_team_id, 'challenge_agreed', null, v_challenge.challenged_team_id);
  perform public.add_team_challenge_event(
    'challenge_agreed', v_challenge.challenger_team_id, v_challenge.challenged_team_id);
end;
$$;

-- Returns {"status": "sent"}, also when somebody of the team did it before,
-- {"status": "accepted"} when the other team had challenged the caller's, or
-- {"status": "rejected", "reason": ...} with no_team, too_small, has_opponent,
-- unavailable or limit.
create function public.challenge_team(p_team_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_challenge_caller();
  v_me public.team_members;
  v_challenge public.team_challenges;
begin
  perform public.lock_team_challenges();
  v_me := public.lock_own_membership();
  if v_me.id is null then
    return jsonb_build_object('status', 'rejected', 'reason', 'no_team');
  elsif not public.is_big_enough_team(v_me.team_id) then
    return jsonb_build_object('status', 'rejected', 'reason', 'too_small');
  elsif public.next_team_opponent(v_me.team_id) is not null then
    return jsonb_build_object('status', 'rejected', 'reason', 'has_opponent');
  end if;

  select * into v_challenge from public.team_challenges
   where challenger_team_id = p_team_id and challenged_team_id = v_me.team_id and declined_at is null;
  if v_challenge.id is not null and public.is_big_enough_team(p_team_id) then
    perform public.agree_on_team_match(v_challenge.id, v_user_id);
    return jsonb_build_object('status', 'accepted');
  end if;

  select * into v_challenge from public.team_challenges
   where challenger_team_id = v_me.team_id and challenged_team_id = p_team_id;
  if v_challenge.id is not null and v_challenge.declined_at is null then
    return jsonb_build_object('status', 'sent');
  end if;
  if v_challenge.id is not null
     or p_team_id = v_me.team_id
     or public.next_team_opponent(p_team_id) is not null
     or not exists (select 1 from public.teams where id = p_team_id and is_listed and closed_at is null)
     or not exists (select 1 from public.pairable_teams() where team_id = p_team_id) then
    return jsonb_build_object('status', 'rejected', 'reason', 'unavailable');
  end if;
  if (select count(*) from public.team_challenges
       where challenger_team_id = v_me.team_id and declined_at is null)
       >= public.app_setting('team_open_challenges') then
    return jsonb_build_object('status', 'rejected', 'reason', 'limit');
  end if;

  insert into public.team_challenges (challenger_team_id, challenged_team_id) values (v_me.team_id, p_team_id);
  insert into public.team_messages (team_id, kind, user_id, other_team_id) values
    (v_me.team_id, 'challenge_sent', v_user_id, p_team_id),
    (p_team_id, 'challenge_received', null, v_me.team_id);
  perform public.add_team_challenge_event('challenged', p_team_id, v_me.team_id);
  return jsonb_build_object('status', 'sent');
end;
$$;

-- Returns accepted, declined, too_small (the caller's team) or invalid. The other
-- team is not told about a refusal, the caller's team just disappears from its list.
create function public.answer_team_challenge(p_challenge_id uuid, p_accept boolean)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_challenge_caller();
  v_me public.team_members;
  v_challenge public.team_challenges;
begin
  if p_accept is null then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  perform public.lock_team_challenges();
  v_me := public.lock_own_membership();
  select * into v_challenge from public.team_challenges
   where id = p_challenge_id and challenged_team_id = v_me.team_id
     and accepted_at is null and declined_at is null;
  if v_challenge.id is null then
    return 'invalid';
  end if;
  if not p_accept then
    update public.team_challenges set declined_at = now() where id = v_challenge.id;
    insert into public.team_messages (team_id, kind, user_id, other_team_id)
    values (v_me.team_id, 'challenge_declined', v_user_id, v_challenge.challenger_team_id);
    return 'declined';
  end if;
  if not public.is_big_enough_team(v_me.team_id) then
    return 'too_small';
  end if;
  if not public.is_big_enough_team(v_challenge.challenger_team_id) then
    delete from public.team_challenges where id = v_challenge.id;
    return 'invalid';
  end if;
  perform public.agree_on_team_match(v_challenge.id, v_user_id);
  return 'accepted';
end;
$$;

-- For the captain. Returns whether it was done. What was sent before stays.
create function public.set_team_listed(p_is_listed boolean)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_me public.team_members;
begin
  perform public.team_challenge_caller();
  v_me := public.lock_own_membership();
  if v_me.is_captain is not true or p_is_listed is null then
    return false;
  end if;
  update public.teams set is_listed = p_is_listed where id = v_me.team_id;
  return true;
end;
$$;

-- The opponent of a team that ended is free again.
create function public.delete_challenges_of_closed_team()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.team_challenges where new.id in (challenger_team_id, challenged_team_id);
  return null;
end;
$$;

create trigger teams_closed_challenges
  after update of closed_at on public.teams
  for each row when (old.closed_at is null and new.closed_at is not null)
  execute function public.delete_challenges_of_closed_team();

-- ---------------------------------------------------------------------------
-- Opening a round
-- ---------------------------------------------------------------------------

-- New: first the teams that agreed on a match, then the others as before.
create or replace function public.pair_teams(p_round_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_waiting uuid[];
  v_team uuid;
  v_other uuid;
begin
  perform public.lock_team_challenges();
  -- A challenge counts as activity, so only the size matters here.
  if public.app_setting('team_challenges_enabled') = 1 then
    perform public.add_team_match(p_round_id, c.challenger_team_id, c.challenged_team_id)
       from public.team_challenges c
      where c.accepted_at is not null
        and public.is_big_enough_team(c.challenger_team_id)
        and public.is_big_enough_team(c.challenged_team_id);
  end if;
  delete from public.team_challenges;

  select array_agg(s.team_id order by s.had_no_pair desc, random()) into v_waiting
    from (
      select m.team_id,
             coalesce((select not exists (select 1 from public.team_match_sides o
                                           where o.match_id = l.match_id and o.side <> l.side)
                         from public.team_match_sides l
                         join public.team_rounds r on r.id = l.round_id
                        where l.team_id = m.team_id
                        order by r.week desc limit 1), false) as had_no_pair
        from public.pairable_teams() m
       where not exists (select 1 from public.team_match_sides s
                          where s.round_id = p_round_id and s.team_id = m.team_id)
    ) s;

  while cardinality(v_waiting) >= 2 loop
    v_team := v_waiting[1];
    select c.team_id into v_other
      from unnest(v_waiting[2:]) as c(team_id)
     order by (select max(r.week)
                 from public.team_match_sides a
                 join public.team_match_sides b on b.match_id = a.match_id and b.side <> a.side
                 join public.team_rounds r on r.id = a.round_id
                where a.team_id = v_team and b.team_id = c.team_id) nulls first,
              abs((select count(*) from public.team_members m where m.team_id = c.team_id and m.left_at is null)
                - (select count(*) from public.team_members m where m.team_id = v_team and m.left_at is null)),
              random()
     limit 1;
    perform public.add_team_match(p_round_id, v_team, v_other);
    v_waiting := array_remove(array_remove(v_waiting, v_team), v_other);
  end loop;

  perform public.add_team_match(p_round_id, t.id)
     from public.teams t
    where t.closed_at is null
      and not exists (select 1 from public.team_match_sides s
                       where s.round_id = p_round_id and s.team_id = t.id)
      and exists (select 1 from public.team_members m
                   where m.team_id = t.id and m.left_at is null
                     and public.last_active_at(m.user_id) >= public.team_idle_limit());
end;
$$;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
revoke all on function
  public.team_challenge_caller(),
  public.lock_team_challenges(),
  public.is_big_enough_team(uuid),
  public.pairable_teams(),
  public.next_team_opponent(uuid),
  public.next_team_round_at(timestamptz),
  public.stranger_team_to_json(uuid),
  public.add_team_challenge_event(text, uuid, uuid),
  public.list_challengeable_teams(),
  public.get_team_challenges(),
  public.agree_on_team_match(uuid, uuid),
  public.challenge_team(uuid),
  public.answer_team_challenge(uuid, boolean),
  public.set_team_listed(boolean),
  public.delete_challenges_of_closed_team()
  from public, anon, authenticated, service_role;
grant execute on function
  public.list_challengeable_teams(),
  public.get_team_challenges(),
  public.challenge_team(uuid),
  public.answer_team_challenge(uuid, boolean),
  public.set_team_listed(boolean)
  to authenticated;
