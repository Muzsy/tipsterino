-- The weekly match of teams: everybody tips on the same matches, without a stake,
-- and the average of the tippers is the result of the team. Contract is verified
-- by supabase/sql_checks/team_matches_checks.sql. See docs/core_logic/teams.md.
--
-- Clients have no privilege on the tables. The tips of the others only leave the
-- server through team_match_to_json(), after the kickoff.

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('team_round_matches', 5, 1, 20, 'Csapatmeccs: ennyi meccsre tippel mindenki egy héten'),
  ('team_round_min_matches', 3, 1, 20, 'Csapatmeccs: péntektől ennyi meccs is elég az induláshoz'),
  ('team_min_tippers', 3, 1, 50, 'Csapatmeccs: a pontok összegét legalább ennyivel osztjuk'),
  ('team_win_xp', 30, 0, 1000, 'Csapatmeccs: a győztes csapat tippelőinek XP-je');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
create table public.team_rounds (
  id uuid primary key default gen_random_uuid(),
  -- The Monday of the week, by the Hungarian calendar.
  week date not null unique,
  -- Rule at the time of opening; later setting changes do not apply.
  postponed_wait_hours integer not null,
  created_at timestamptz not null default now(),
  finished_at timestamptz
);

create table public.team_round_fixtures (
  round_id uuid not null references public.team_rounds (id) on delete cascade,
  fixture_id bigint not null references public.fixtures (id),
  -- Fixed at opening, so the same tip is worth the same for everybody.
  home numeric(8, 2) not null check (home > 1),
  draw numeric(8, 2) not null check (draw > 1),
  away numeric(8, 2) not null check (away > 1),
  original_kickoff_at timestamptz not null,
  result text check (result in ('home', 'draw', 'away', 'void')),
  primary key (round_id, fixture_id)
);

comment on column public.team_round_fixtures.result is
  'Null until the match is decided. Never changes afterwards.';

create index team_round_fixtures_open_idx on public.team_round_fixtures (fixture_id)
  where result is null;

-- One match of a round. With a single side the opponent is not a team, see
-- team_opponent_points().
create table public.team_matches (
  id uuid primary key default gen_random_uuid(),
  round_id uuid not null references public.team_rounds (id) on delete cascade,
  finished_at timestamptz,
  -- Null while undecided, and after a draw. 2 without a second side: the team lost.
  winner_side smallint check (winner_side in (1, 2)),
  -- Set at the end, for a match with a single side.
  field_kind text check (field_kind in ('field', 'favourites')),
  field_points numeric(8, 2),
  constraint team_matches_winner_finished check (winner_side is null or finished_at is not null)
);

create index team_matches_round_idx on public.team_matches (round_id);

create table public.team_match_sides (
  match_id uuid not null references public.team_matches (id) on delete cascade,
  side smallint not null check (side in (1, 2)),
  round_id uuid not null references public.team_rounds (id) on delete cascade,
  team_id uuid not null references public.teams (id) on delete cascade,
  -- Set at the end, so a deleted account does not change an old result.
  points numeric(8, 2),
  tippers integer,
  primary key (match_id, side),
  constraint team_match_sides_one_match unique (round_id, team_id)
);

create index team_match_sides_team_idx on public.team_match_sides (team_id);

-- Whoever tipped in a round, and for which team. A later change of the team does
-- not take the points along.
create table public.team_entries (
  round_id uuid not null references public.team_rounds (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  team_id uuid not null references public.teams (id) on delete cascade,
  submitted_at timestamptz not null default now(),
  primary key (round_id, user_id)
);

create index team_entries_user_idx on public.team_entries (user_id);
create index team_entries_team_idx on public.team_entries (team_id);

create table public.team_tips (
  round_id uuid not null,
  user_id uuid not null,
  fixture_id bigint not null,
  outcome text not null check (outcome in ('home', 'draw', 'away')),
  submitted_at timestamptz not null default now(),
  primary key (round_id, user_id, fixture_id),
  foreign key (round_id, user_id)
    references public.team_entries (round_id, user_id) on delete cascade,
  foreign key (round_id, fixture_id)
    references public.team_round_fixtures (round_id, fixture_id) on delete cascade
);

alter table public.team_rounds enable row level security;
alter table public.team_round_fixtures enable row level security;
alter table public.team_matches enable row level security;
alter table public.team_match_sides enable row level security;
alter table public.team_entries enable row level security;
alter table public.team_tips enable row level security;
revoke all on table public.team_rounds, public.team_round_fixtures, public.team_matches,
  public.team_match_sides, public.team_entries, public.team_tips
  from public, anon, authenticated, service_role;

-- The results of these matches are asked for too, as soon as somebody tipped.
create or replace view public.awaited_matches as
  select t.fixture_id, t.original_kickoff_at,
         t.original_kickoff_at + make_interval(hours => k.postponed_wait_hours) as deadline
    from public.ticket_tips t
    join public.tickets k on k.id = t.ticket_id
   where t.status = 'open'
  union all
  select cf.fixture_id, cf.original_kickoff_at,
         cf.original_kickoff_at + make_interval(hours => c.postponed_wait_hours)
    from public.challenge_fixtures cf
    join public.challenges c on c.id = cf.challenge_id
   where cf.result is null and c.status = 'accepted'
  union all
  select rf.fixture_id, rf.original_kickoff_at,
         rf.original_kickoff_at + make_interval(hours => r.postponed_wait_hours)
    from public.team_round_fixtures rf
    join public.team_rounds r on r.id = rf.round_id
   where rf.result is null and r.finished_at is null
     and exists (select 1 from public.team_entries e where e.round_id = r.id);

-- ---------------------------------------------------------------------------
-- Points
-- ---------------------------------------------------------------------------

-- Tips can be given and changed until the first match closes. A kickoff moved
-- later does not open it again.
create function public.team_round_closes_at(p_round_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select min(least(rf.original_kickoff_at, f.kickoff_at))
           - make_interval(mins => public.app_setting('bet_close_minutes'))
    from public.team_round_fixtures rf
    join public.fixtures f on f.id = rf.fixture_id
   where rf.round_id = p_round_id;
$$;

-- Everybody who tipped in the round. A hit is worth its odds, everything else nothing.
create function public.team_round_scores(p_round_id uuid)
returns table (user_id uuid, team_id uuid, points numeric, hits bigint)
language sql
stable
security definer
set search_path = ''
as $$
  select e.user_id, e.team_id,
         coalesce(sum(case rf.result when 'home' then rf.home when 'draw' then rf.draw else rf.away end), 0),
         count(rf.fixture_id)
    from public.team_entries e
    join public.team_tips t on t.round_id = e.round_id and t.user_id = e.user_id
    left join public.team_round_fixtures rf
      on rf.round_id = t.round_id and rf.fixture_id = t.fixture_id and rf.result = t.outcome
   where e.round_id = p_round_id
   group by e.user_id, e.team_id;
$$;

-- The average of the tippers, but divided by at least team_min_tippers: one or two
-- of them cannot win alone for the whole team.
create function public.team_points(p_round_id uuid, p_team_id uuid, out points numeric, out tippers integer)
language sql
stable
security definer
set search_path = ''
as $$
  select round(coalesce(sum(s.points), 0)
               / greatest(count(*), public.app_setting('team_min_tippers')), 2),
         count(*)::integer
    from public.team_round_scores(p_round_id) s
   where s.team_id = p_team_id;
$$;

-- The opponent of a team without a pair. field: the average of everybody in the
-- other teams. With too few of them, favourites: always the lowest odds.
create function public.team_opponent_points(
  p_round_id uuid, p_team_id uuid, out kind text, out points numeric, out tippers integer)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  select 'field', round(avg(s.points), 2), count(*)::integer into kind, points, tippers
    from public.team_round_scores(p_round_id) s
   where s.team_id <> p_team_id;
  if tippers < public.app_setting('team_min_tippers') then
    select 'favourites', coalesce(sum(x.lowest) filter (where rf.result = case
               when rf.home = x.lowest then 'home' when rf.away = x.lowest then 'away' else 'draw' end), 0), null
      into kind, points, tippers
      from public.team_round_fixtures rf
      cross join lateral (select least(rf.home, rf.draw, rf.away) as lowest) x
     where rf.round_id = p_round_id;
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Opening a round
-- ---------------------------------------------------------------------------
create function public.add_team_match(p_round_id uuid, p_team_1 uuid, p_team_2 uuid default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_match_id uuid;
begin
  insert into public.team_matches (round_id) values (p_round_id) returning id into v_match_id;
  insert into public.team_match_sides (match_id, side, round_id, team_id)
  select v_match_id, t.side, p_round_id, t.team_id
    from (values (1::smallint, p_team_1), (2::smallint, p_team_2)) as t(side, team_id)
   where t.team_id is not null;
end;
$$;

-- Pairs the teams that are big enough and have an active member: whom they met
-- longest ago, then the closest size. The others play against the field. Whoever
-- had no pair the last time comes first.
create function public.pair_teams(p_round_id uuid)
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
  select array_agg(s.team_id order by s.had_no_pair desc, random()) into v_waiting
    from (
      select m.team_id,
             coalesce((select not exists (select 1 from public.team_match_sides o
                                           where o.match_id = l.match_id and o.side <> l.side)
                         from public.team_match_sides l
                         join public.team_rounds r on r.id = l.round_id
                        where l.team_id = m.team_id
                        order by r.week desc limit 1), false) as had_no_pair
        from public.team_members m
       where m.left_at is null
       group by m.team_id
      having count(*) >= public.app_setting('team_min_tippers')
         and bool_or(public.last_active_at(m.user_id) >= public.team_idle_limit())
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

-- Opens the round of the week from Tuesday 10:00, once there are enough matches
-- between Friday and Sunday. From Friday fewer are enough: the source may only
-- know the matches of the next days. Returns the round, or null.
create function public.open_team_round(p_now timestamptz default now())
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_monday timestamp := date_trunc('week', p_now at time zone 'Europe/Budapest');
  v_friday timestamptz := (v_monday + interval '4 days') at time zone 'Europe/Budapest';
  v_round_id uuid;
  v_fixtures bigint[];
begin
  if public.app_setting('teams_enabled') = 0
     or p_now < (v_monday + interval '1 day 10 hours') at time zone 'Europe/Budapest'
     or not exists (select 1 from public.teams where closed_at is null) then
    return null;
  end if;
  perform pg_advisory_xact_lock(hashtext('open_team_round'));
  if exists (select 1 from public.team_rounds where week = v_monday::date) then
    return null;
  end if;

  -- The most open match of each league first, then the second ones, and so on.
  select array_agg(c.id) into v_fixtures
    from (
      select f.id
        from public.fixtures f
        join public.leagues l on l.id = f.league_id and l.is_enabled
        join public.odds o on o.fixture_id = f.id
       where f.status = 'NS'
         and f.kickoff_at >= greatest(v_friday, p_now + interval '3 hours')
         and f.kickoff_at < (v_monday + interval '7 days') at time zone 'Europe/Budapest'
         and p_now < o.updated_at + make_interval(hours => public.app_setting('odds_stale_hours'))
       order by row_number() over (partition by l.id order by least(o.home, o.draw, o.away) desc, f.id),
                l.sort_order, f.id
       limit public.app_setting('team_round_matches')
    ) c;
  if coalesce(cardinality(v_fixtures), 0) < (case
       when p_now >= v_friday
         then least(public.app_setting('team_round_min_matches'), public.app_setting('team_round_matches'))
       else public.app_setting('team_round_matches') end) then
    return null;
  end if;

  insert into public.team_rounds (week, postponed_wait_hours)
  values (v_monday::date, public.app_setting('postponed_wait_hours'))
  returning id into v_round_id;
  insert into public.team_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at)
  select v_round_id, f.id, o.home, o.draw, o.away, f.kickoff_at
    from public.fixtures f
    join public.odds o on o.fixture_id = f.id
   where f.id = any (v_fixtures);
  perform public.pair_teams(v_round_id);
  perform public.add_team_event(m.user_id, 'round', m.team_id)
     from public.team_match_sides s
     join public.team_members m on m.team_id = s.team_id and m.left_at is null
    where s.round_id = v_round_id;
  return v_round_id;
end;
$$;

-- A team founded or woken up after the opening plays against the field.
create function public.ensure_team_match(p_team_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_round_id uuid;
begin
  select r.id into v_round_id from public.team_rounds r
   where r.finished_at is null
     and now() < public.team_round_closes_at(r.id)
     and not exists (select 1 from public.team_match_sides s
                      where s.round_id = r.id and s.team_id = p_team_id);
  if v_round_id is not null then
    perform public.add_team_match(v_round_id, p_team_id);
  end if;
exception when unique_violation then
  null; -- Another member was faster.
end;
$$;

-- ---------------------------------------------------------------------------
-- Reading
-- ---------------------------------------------------------------------------

-- A new team counts from the next round: whoever was in another one since the
-- opening, or already tipped for it, cannot tip.
create function public.can_tip_for_team(p_round_id uuid, p_team_id uuid, p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select not exists (
           select 1 from public.team_entries e
            where e.round_id = p_round_id and e.user_id = p_user_id and e.team_id <> p_team_id)
     and not exists (
           select 1
             from public.team_members m
             join public.team_rounds r on r.id = p_round_id
            where m.user_id = p_user_id and m.team_id <> p_team_id and m.left_at >= r.created_at);
$$;

-- The two sides of a match from the view of one team.
create function public.team_match_result(p_match public.team_matches, p_team_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'round_id', p_match.round_id,
    'week', r.week,
    'closed_at', p_match.finished_at,
    'my_points', case when p_match.finished_at is null then mine.points else me.points end,
    'their_points', case
      when p_match.finished_at is not null then coalesce(them.points, p_match.field_points)
      when them.team_id is not null then theirs.points else field.points end,
    -- A team that ended has no name.
    'opponent_kind', case when them.team_id is not null then 'team'
                          else coalesce(p_match.field_kind, field.kind) end,
    'opponent_name', t.name,
    'result', case when p_match.finished_at is not null then
      case when p_match.winner_side is null then 'draw'
           when p_match.winner_side = me.side then 'won' else 'lost' end end)
  from public.team_match_sides me
  join public.team_rounds r on r.id = me.round_id
  left join public.team_match_sides them on them.match_id = me.match_id and them.side <> me.side
  left join public.teams t on t.id = them.team_id
  cross join lateral public.team_points(me.round_id, me.team_id) mine
  left join lateral public.team_points(me.round_id, them.team_id) theirs on them.team_id is not null
  left join lateral public.team_opponent_points(me.round_id, me.team_id) field on them.team_id is null
  where me.match_id = p_match.id and me.team_id = p_team_id;
$$;

-- A match as a member of the team may see it: also who tipped, and after the
-- kickoff what they tipped. Of the opponent only the points are shown.
create function public.team_match_to_json(p_match public.team_matches, p_team_id uuid, p_viewer uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public.team_match_result(p_match, p_team_id) || jsonb_build_object(
    'closes_at', s.closes_at,
    'can_tip', now() < s.closes_at and public.can_tip_for_team(p_match.round_id, p_team_id, p_viewer),
    'win_xp', public.app_setting('team_win_xp'),
    'min_tippers', public.app_setting('team_min_tippers'),
    'players', (
      select jsonb_agg(
               jsonb_build_object(
                 'user_id', p.id,
                 'nickname', p.nickname,
                 'avatar_key', p.avatar_key,
                 'is_me', u.user_id = p_viewer,
                 'has_tipped', c.user_id is not null,
                 'points', c.points,
                 'hits', c.hits)
               order by c.points desc nulls last, p.nickname, u.user_id)
        from (select m.user_id from public.team_members m
               where m.team_id = p_team_id and m.left_at is null
              union
              select e.user_id from public.team_entries e
               where e.round_id = p_match.round_id and e.team_id = p_team_id) u
        -- The view leaves out blocked pairs.
        left join public.public_profiles p on p.id = u.user_id
        left join public.team_round_scores(p_match.round_id) c
          on c.user_id = u.user_id and c.team_id = p_team_id),
    'matches', (
      select jsonb_agg(
               jsonb_build_object(
                 'fixture_id', f.id,
                 'league_name', l.name,
                 'home_team', f.home_team,
                 'away_team', f.away_team,
                 'kickoff_at', f.kickoff_at,
                 'home_goals', f.home_goals,
                 'away_goals', f.away_goals,
                 'odds_home', rf.home,
                 'odds_draw', rf.draw,
                 'odds_away', rf.away,
                 'result', rf.result,
                 'my_outcome', (
                   select x.outcome
                     from public.team_tips x
                     join public.team_entries e on e.round_id = x.round_id and e.user_id = x.user_id
                    where x.round_id = rf.round_id and x.fixture_id = rf.fixture_id
                      and x.user_id = p_viewer and e.team_id = p_team_id),
                 -- Only once nobody can change a tip any more and the match has
                 -- started. This is the only place that gives them away.
                 'tips', case
                   when now() >= s.closes_at and (now() >= f.kickoff_at or rf.result is not null)
                   then (
                     select coalesce(jsonb_agg(
                              jsonb_build_object(
                                'nickname', p.nickname,
                                'avatar_key', p.avatar_key,
                                'outcome', x.outcome)
                              order by p.nickname, x.user_id), '[]'::jsonb)
                       from public.team_tips x
                       join public.team_entries e on e.round_id = x.round_id and e.user_id = x.user_id
                       left join public.public_profiles p on p.id = x.user_id
                      where x.round_id = rf.round_id and x.fixture_id = rf.fixture_id
                        and e.team_id = p_team_id and x.user_id <> p_viewer) end)
               order by f.kickoff_at, f.id)
        from public.team_round_fixtures rf
        join public.fixtures f on f.id = rf.fixture_id
        join public.leagues l on l.id = f.league_id
       where rf.round_id = p_match.round_id)
  )
  from (select public.team_round_closes_at(p_match.round_id) as closes_at) s;
$$;

-- A match of the caller's team: of the given round, or without one the latest.
-- Null without a team or a match.
create function public.get_team_match(p_round_id uuid default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_caller();
  v_team_id uuid;
begin
  select team_id into v_team_id
    from public.team_members where user_id = v_user_id and left_at is null;
  if v_team_id is null then
    return null;
  end if;
  perform public.ensure_team_match(v_team_id);
  return (
    select public.team_match_to_json(m, v_team_id, v_user_id)
      from public.team_match_sides s
      join public.team_matches m on m.id = s.match_id
      join public.team_rounds r on r.id = s.round_id
     where s.team_id = v_team_id and (p_round_id is null or r.id = p_round_id)
     order by r.week desc
     limit 1);
end;
$$;

-- The finished matches of the caller's team, newest first. The next page starts
-- after the week of the last one.
create function public.list_team_matches(p_limit integer default 20, p_before date default null)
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
    select public.team_match_result(m, s.team_id)
      from public.team_members me
      join public.team_match_sides s on s.team_id = me.team_id
      join public.team_matches m on m.id = s.match_id and m.finished_at is not null
      join public.team_rounds r on r.id = s.round_id
     where me.user_id = v_user_id and me.left_at is null
       and (p_before is null or r.week < p_before)
     order by r.week desc
     limit least(greatest(coalesce(p_limit, 20), 1), 100);
end;
$$;

-- The team also gets its record: all results, and the last five, newest first.
create or replace function public.team_to_json(p_team_id uuid, p_viewer uuid)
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
       where m.team_id = t.id and m.left_at is null),
    'record', (
      select jsonb_build_object(
               'won', count(*) filter (where x.result = 'won'),
               'draw', count(*) filter (where x.result = 'draw'),
               'lost', count(*) filter (where x.result = 'lost'),
               'latest', coalesce(jsonb_agg(x.result order by x.week desc) filter (where x.n <= 5), '[]'::jsonb))
        from (
          select r.week,
                 case when w.winner_side is null then 'draw'
                      when w.winner_side = s.side then 'won' else 'lost' end as result,
                 row_number() over (order by r.week desc) as n
            from public.team_match_sides s
            join public.team_matches w on w.id = s.match_id and w.finished_at is not null
            join public.team_rounds r on r.id = s.round_id
           where s.team_id = t.id) x)
  )
  from public.teams t
  join public.team_members me
    on me.team_id = t.id and me.user_id = p_viewer and me.left_at is null
  where t.id = p_team_id;
$$;

-- ---------------------------------------------------------------------------
-- Tipping
-- ---------------------------------------------------------------------------

-- Saves or changes the caller's tips on every match of the round.
-- Returns {"status": "saved", "match": {...}} or {"status": "rejected", "reason": ...}
-- with not_found, closed or next_round (changed team during this one).
create function public.submit_team_tips(p_round_id uuid, p_tips jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_me public.team_members := public.lock_own_membership();
  v_now timestamptz;
begin
  perform public.check_challenge_tips(p_tips);
  perform 1 from public.team_rounds where id = p_round_id for share;
  if not found or v_me.id is null then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  v_now := clock_timestamp();
  if v_now >= public.team_round_closes_at(p_round_id) then
    return jsonb_build_object('status', 'rejected', 'reason', 'closed');
  end if;
  if not public.can_tip_for_team(p_round_id, v_me.team_id, v_me.user_id) then
    return jsonb_build_object('status', 'rejected', 'reason', 'next_round');
  end if;
  -- Exactly one tip on each match.
  if (select array_agg((tip ->> 'fixture_id')::bigint order by (tip ->> 'fixture_id')::bigint)
        from jsonb_array_elements(p_tips) as tip)
     is distinct from
     (select array_agg(fixture_id order by fixture_id)
        from public.team_round_fixtures where round_id = p_round_id) then
    raise exception 'invalid_request' using errcode = '22023';
  end if;

  perform public.ensure_team_match(v_me.team_id);
  insert into public.team_entries (round_id, user_id, team_id, submitted_at)
  values (p_round_id, v_me.user_id, v_me.team_id, v_now)
  on conflict (round_id, user_id) do nothing;
  insert into public.team_tips as t (round_id, user_id, fixture_id, outcome, submitted_at)
  select p_round_id, v_me.user_id, s.fixture_id, s.outcome, v_now
    from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text)
  on conflict (round_id, user_id, fixture_id) do update
    set outcome = excluded.outcome, submitted_at = excluded.submitted_at
    where t.outcome <> excluded.outcome;
  return jsonb_build_object('status', 'saved', 'match', public.get_team_match(p_round_id));
end;
$$;

-- ---------------------------------------------------------------------------
-- Closing
-- ---------------------------------------------------------------------------
alter table public.xp_ledger
  drop constraint xp_ledger_source_check,
  add constraint xp_ledger_source_check check (source in ('task', 'challenge', 'team_match'));

comment on column public.xp_ledger.reference_id is
  'What the XP was given for: the id of the task round, of the challenge or of the team match.';

-- Decides the matches of a round. A match without a tipper on the side of a team
-- did not happen, unless the other team did tip.
create function public.finish_team_round(p_round_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_xp integer := public.app_setting('team_win_xp');
begin
  update public.team_match_sides s
     set points = (public.team_points(s.round_id, s.team_id)).points,
         tippers = (public.team_points(s.round_id, s.team_id)).tippers
   where s.round_id = p_round_id;
  delete from public.team_matches m
   where m.round_id = p_round_id
     and not exists (select 1 from public.team_match_sides s where s.match_id = m.id and s.tippers > 0);

  update public.team_matches m
     set field_kind = o.kind, field_points = o.points
    from public.team_match_sides s
    cross join lateral public.team_opponent_points(s.round_id, s.team_id) o
   where m.round_id = p_round_id and s.match_id = m.id
     and not exists (select 1 from public.team_match_sides t where t.match_id = m.id and t.side <> s.side);
  update public.team_matches m
     set finished_at = now(),
         winner_side = case when p.first > p.second then 1 when p.second > p.first then 2 end
    from (
      select a.match_id, a.points as first, coalesce(b.points, w.field_points) as second
        from public.team_match_sides a
        join public.team_matches w on w.id = a.match_id
        left join public.team_match_sides b on b.match_id = a.match_id and b.side = 2
       where a.side = 1 and a.round_id = p_round_id
    ) p
   where m.id = p.match_id;
  update public.team_rounds set finished_at = now() where id = p_round_id;

  if v_xp > 0 then
    insert into public.xp_ledger (user_id, source, reference_id, amount)
    select e.user_id, 'team_match', m.id::text, v_xp
      from public.team_matches m
      join public.team_match_sides s on s.match_id = m.id and s.side = m.winner_side
      join public.team_entries e on e.round_id = m.round_id and e.team_id = s.team_id
     where m.round_id = p_round_id
    on conflict do nothing;
  end if;
  insert into public.user_events (user_id, type, code, amount, payload)
  select e.user_id, 'team',
         case when m.winner_side is null then 'draw' when m.winner_side = s.side then 'won' else 'lost' end,
         case when m.winner_side = s.side then nullif(v_xp, 0) end,
         jsonb_build_object('team_id', t.id, 'team_name', t.name, 'round_id', m.round_id)
    from public.team_matches m
    join public.team_match_sides s on s.match_id = m.id
    join public.teams t on t.id = s.team_id
    join public.team_entries e on e.round_id = m.round_id and e.team_id = s.team_id
   where m.round_id = p_round_id;
end;
$$;

-- Records the results and closes the rounds whose matches are all decided. A
-- failing round does not stop the others. Safe to repeat.
create function public.settle_team_rounds()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_finished integer := 0;
  v_failed integer := 0;
begin
  perform pg_advisory_xact_lock(hashtext('settle_team_rounds'));
  for v_id in
    select id from public.team_rounds
     where finished_at is null and now() >= public.team_round_closes_at(id)
     order by week
  loop
    begin
      perform 1 from public.team_rounds where id = v_id for update;
      -- Without a tip nobody waits for the results.
      if exists (select 1 from public.team_entries where round_id = v_id) then
        update public.team_round_fixtures rf
           set result = x.result
          from (
            select f.id, public.match_result(
                     f,
                     o.original_kickoff_at + make_interval(hours => r.postponed_wait_hours),
                     (select max(t.submitted_at) from public.team_tips t
                       where t.round_id = v_id and t.fixture_id = f.id)
                   ) as result
              from public.team_round_fixtures o
              join public.team_rounds r on r.id = o.round_id
              join public.fixtures f on f.id = o.fixture_id
             where o.round_id = v_id and o.result is null
          ) x
         where rf.round_id = v_id and rf.fixture_id = x.id and x.result is not null;
        continue when exists (
          select 1 from public.team_round_fixtures where round_id = v_id and result is null);
      end if;
      perform public.finish_team_round(v_id);
      v_finished := v_finished + 1;
    exception when others then
      v_failed := v_failed + 1;
      raise warning 'team round % was not closed: % (%)', v_id, sqlerrm, sqlstate;
    end;
  end loop;
  return jsonb_build_object('finished', v_finished, 'failed', v_failed);
end;
$$;

-- ---------------------------------------------------------------------------
-- Activity: playing for the team counts, and counts most for a successor
-- ---------------------------------------------------------------------------
create or replace function public.last_active_at(p_user_id uuid)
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
    (select max(submitted_at) from public.team_tips where user_id = p_user_id),
    (select max(joined_at) from public.team_members where user_id = p_user_id));
$$;

-- Who takes over: nobody who rests if there is an active one, then who tipped in
-- the most of the last four rounds, then who was active most recently.
create or replace function public.next_captain(p_team_id uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select m.id
    from public.team_members m
    cross join lateral (select public.last_active_at(m.user_id) as at) a
   where m.team_id = p_team_id and m.left_at is null and not m.is_captain
   order by a.at >= public.team_idle_limit() desc,
            (select count(*)
               from public.team_entries e
               join (select id from public.team_rounds order by week desc limit 4) r on r.id = e.round_id
              where e.user_id = m.user_id and e.team_id = p_team_id) desc,
            a.at desc, m.joined_at, m.id
   limit 1;
$$;

-- ---------------------------------------------------------------------------
-- Privileges and schedule
-- ---------------------------------------------------------------------------
revoke all on function
  public.team_round_closes_at(uuid),
  public.team_round_scores(uuid),
  public.team_points(uuid, uuid),
  public.team_opponent_points(uuid, uuid),
  public.add_team_match(uuid, uuid, uuid),
  public.pair_teams(uuid),
  public.open_team_round(timestamptz),
  public.ensure_team_match(uuid),
  public.can_tip_for_team(uuid, uuid, uuid),
  public.team_match_result(public.team_matches, uuid),
  public.team_match_to_json(public.team_matches, uuid, uuid),
  public.get_team_match(uuid),
  public.list_team_matches(integer, date),
  public.submit_team_tips(uuid, jsonb),
  public.finish_team_round(uuid),
  public.settle_team_rounds()
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_team_match(uuid),
  public.list_team_matches(integer, date),
  public.submit_team_tips(uuid, jsonb)
  to authenticated;

-- Shortly after each download of the matches.
select cron.schedule('open-team-round', '9,39 * * * *', 'select public.open_team_round()');
-- Together with the tickets and challenges.
select cron.schedule('settle-team-rounds', '3-59/5 * * * *', 'select public.settle_team_rounds()');
