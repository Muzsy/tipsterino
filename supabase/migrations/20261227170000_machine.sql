-- Beat the machine: five matches a week against the predictions of the match data
-- source. Scored like a challenge, without a stake; a win is worth XP.
-- Contract is verified by supabase/sql_checks/machine_checks.sql.
-- See docs/core_logic/machine.md.
--
-- Switched off at first. The tips of the machine only leave the server through
-- get_machine_round(), after the kickoff: it is an opponent, not a tipster.

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('machine_enabled', 0, 0, 1, 'Győzd le a gépet (0 = ki, 1 = be)'),
  ('machine_round_matches', 5, 1, 20, 'Győzd le a gépet: ennyi meccs van egy héten'),
  ('machine_round_min_matches', 3, 1, 20, 'Győzd le a gépet: péntektől ennyi meccs is elég az induláshoz'),
  ('machine_win_xp', 30, 0, 1000, 'Győzd le a gépet: a győzelem XP-je');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
create table public.machine_rounds (
  id uuid primary key default gen_random_uuid(),
  -- The Monday of the week, by the Hungarian calendar.
  week date not null unique,
  -- Rule at the time of opening; later setting changes do not apply.
  postponed_wait_hours integer not null,
  created_at timestamptz not null default now(),
  finished_at timestamptz
);

create table public.machine_round_fixtures (
  round_id uuid not null references public.machine_rounds (id) on delete cascade,
  fixture_id bigint not null references public.fixtures (id),
  -- Fixed at opening, so the same tip is worth the same for everybody.
  home numeric(8, 2) not null check (home > 1),
  draw numeric(8, 2) not null check (draw > 1),
  away numeric(8, 2) not null check (away > 1),
  original_kickoff_at timestamptz not null,
  -- The prediction in percents. Without one the machine tips the favourite.
  chance_home integer check (chance_home between 0 and 100),
  chance_draw integer check (chance_draw between 0 and 100),
  chance_away integer check (chance_away between 0 and 100),
  prediction_requested_at timestamptz,
  result text check (result in ('home', 'draw', 'away', 'void')),
  primary key (round_id, fixture_id),
  constraint machine_round_fixtures_whole_prediction
    check (num_nulls(chance_home, chance_draw, chance_away) in (0, 3))
);

comment on column public.machine_round_fixtures.result is
  'Null until the match is decided. Never changes afterwards.';

create index machine_round_fixtures_open_idx on public.machine_round_fixtures (fixture_id)
  where result is null;

create table public.machine_entries (
  round_id uuid not null references public.machine_rounds (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  submitted_at timestamptz not null default now(),
  -- Null until the round is over.
  result text check (result in ('won', 'lost', 'draw')),
  primary key (round_id, user_id)
);

create index machine_entries_user_idx on public.machine_entries (user_id);

create table public.machine_tips (
  round_id uuid not null,
  user_id uuid not null,
  fixture_id bigint not null,
  outcome text not null check (outcome in ('home', 'draw', 'away')),
  submitted_at timestamptz not null default now(),
  primary key (round_id, user_id, fixture_id),
  foreign key (round_id, user_id)
    references public.machine_entries (round_id, user_id) on delete cascade,
  foreign key (round_id, fixture_id)
    references public.machine_round_fixtures (round_id, fixture_id) on delete cascade
);

alter table public.machine_rounds enable row level security;
alter table public.machine_round_fixtures enable row level security;
alter table public.machine_entries enable row level security;
alter table public.machine_tips enable row level security;
revoke all on table public.machine_rounds, public.machine_round_fixtures,
  public.machine_entries, public.machine_tips
  from public, anon, authenticated, service_role;

alter table public.xp_ledger
  drop constraint xp_ledger_source_check,
  add constraint xp_ledger_source_check
    check (source in ('task', 'challenge', 'team_match', 'daily_question', 'badge', 'machine'));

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
     and exists (select 1 from public.team_entries e where e.round_id = r.id)
  union all
  select mf.fixture_id, mf.original_kickoff_at,
         mf.original_kickoff_at + make_interval(hours => r.postponed_wait_hours)
    from public.machine_round_fixtures mf
    join public.machine_rounds r on r.id = mf.round_id
   where mf.result is null and r.finished_at is null
     and exists (select 1 from public.machine_entries e where e.round_id = r.id);

-- ---------------------------------------------------------------------------
-- Opening a round
-- ---------------------------------------------------------------------------

-- The matches of a weekly game between Friday and Sunday, or null while there are
-- not enough. From Friday p_min is enough: the source may only know the matches of
-- the next days.
create function public.week_fixtures(p_now timestamptz, p_count integer, p_min integer)
returns bigint[]
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_monday timestamp := date_trunc('week', p_now at time zone 'Europe/Budapest');
  v_friday timestamptz := (v_monday + interval '4 days') at time zone 'Europe/Budapest';
  v_fixtures bigint[];
begin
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
       limit p_count
    ) c;
  if coalesce(cardinality(v_fixtures), 0)
       < (case when p_now >= v_friday then least(p_min, p_count) else p_count end) then
    return null;
  end if;
  return v_fixtures;
end;
$$;

-- The same as before, with the choice of the matches in week_fixtures().
create or replace function public.open_team_round(p_now timestamptz default now())
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_monday timestamp := date_trunc('week', p_now at time zone 'Europe/Budapest');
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

  v_fixtures := public.week_fixtures(
    p_now, public.app_setting('team_round_matches'), public.app_setting('team_round_min_matches'));
  if v_fixtures is null then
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

-- Opens the round of the week from Tuesday 10:00, once there are enough matches.
create function public.open_machine_round(p_now timestamptz default now())
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_monday timestamp := date_trunc('week', p_now at time zone 'Europe/Budapest');
  v_round_id uuid;
  v_fixtures bigint[];
begin
  if public.app_setting('machine_enabled') = 0
     or p_now < (v_monday + interval '1 day 10 hours') at time zone 'Europe/Budapest' then
    return null;
  end if;
  perform pg_advisory_xact_lock(hashtext('open_machine_round'));
  if exists (select 1 from public.machine_rounds where week = v_monday::date) then
    return null;
  end if;
  v_fixtures := public.week_fixtures(
    p_now, public.app_setting('machine_round_matches'), public.app_setting('machine_round_min_matches'));
  if v_fixtures is null then
    return null;
  end if;

  insert into public.machine_rounds (week, postponed_wait_hours)
  values (v_monday::date, public.app_setting('postponed_wait_hours'))
  returning id into v_round_id;
  insert into public.machine_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at)
  select v_round_id, f.id, o.home, o.draw, o.away, f.kickoff_at
    from public.fixtures f
    join public.odds o on o.fixture_id = f.id
   where f.id = any (v_fixtures);
  return v_round_id;
end;
$$;

-- Tips can be given and changed until the first match closes. A kickoff moved
-- later does not open it again.
create function public.machine_round_closes_at(p_round_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select min(least(mf.original_kickoff_at, f.kickoff_at))
           - make_interval(mins => public.app_setting('bet_close_minutes'))
    from public.machine_round_fixtures mf
    join public.fixtures f on f.id = mf.fixture_id
   where mf.round_id = p_round_id;
$$;

-- ---------------------------------------------------------------------------
-- The machine
-- ---------------------------------------------------------------------------

-- The predictions to download: twice a day until the round closes, a missing one
-- more often.
create function public.predictions_due()
returns setof bigint
language sql
stable
security definer
set search_path = ''
as $$
  select mf.fixture_id
    from public.machine_round_fixtures mf
    join public.machine_rounds r on r.id = mf.round_id and r.finished_at is null
   where public.app_setting('machine_enabled') = 1
     and now() < public.machine_round_closes_at(r.id)
     and coalesce(mf.prediction_requested_at, '-infinity') <=
           now() - case when mf.chance_home is null then interval '3 hours' else interval '12 hours' end
   order by mf.fixture_id;
$$;

-- What is due, marked as asked for.
create function public.claim_predictions_due()
returns setof bigint
language sql
security definer
set search_path = ''
as $$
  update public.machine_round_fixtures
     set prediction_requested_at = now()
   where fixture_id in (select public.predictions_due())
     and round_id in (select id from public.machine_rounds where finished_at is null)
  returning fixture_id;
$$;

-- After the round closed the machine cannot change its mind either.
create function public.save_prediction(p_fixture_id bigint, p_home integer, p_draw integer, p_away integer)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.machine_round_fixtures mf
     set chance_home = p_home, chance_draw = p_draw, chance_away = p_away
   where mf.fixture_id = p_fixture_id
     and now() < public.machine_round_closes_at(mf.round_id);
$$;

-- The likeliest outcome, the one with the lower odds of two equal ones. Without a
-- prediction the lowest odds.
create function public.machine_outcome(p_match public.machine_round_fixtures)
returns text
language sql
immutable
set search_path = ''
as $$
  select o.outcome
    from (values ('home', p_match.chance_home, p_match.home, 1),
                 ('away', p_match.chance_away, p_match.away, 2),
                 ('draw', p_match.chance_draw, p_match.draw, 3)) as o (outcome, chance, odds, n)
   order by o.chance desc nulls last, o.odds, o.n
   limit 1;
$$;

-- ---------------------------------------------------------------------------
-- Reading and tipping
-- ---------------------------------------------------------------------------

-- A hit is worth its odds, everything else nothing.
create function public.machine_points(p_round_id uuid, p_user_id uuid, out mine numeric, out machine numeric)
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(sum(w.odds) filter (where t.outcome = mf.result), 0),
         coalesce(sum(w.odds) filter (where public.machine_outcome(mf) = mf.result), 0)
    from public.machine_round_fixtures mf
    cross join lateral (
      select case mf.result when 'home' then mf.home when 'draw' then mf.draw when 'away' then mf.away end as odds) w
    left join public.machine_tips t
      on t.round_id = mf.round_id and t.fixture_id = mf.fixture_id and t.user_id = p_user_id
   where mf.round_id = p_round_id;
$$;

-- The latest round from the view of the caller. Null while switched off, and
-- before the first round.
create function public.get_machine_round()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.app_setting('machine_enabled') = 0 then
    return null;
  end if;
  return (
    select jsonb_build_object(
      'round_id', r.id,
      'closes_at', s.closes_at,
      'closed_at', r.finished_at,
      'win_xp', public.app_setting('machine_win_xp'),
      'my_points', p.mine,
      'machine_points', p.machine,
      'has_tipped', e.user_id is not null,
      'result', e.result,
      'record', (
        select jsonb_build_object(
                 'won', count(*) filter (where x.result = 'won'),
                 'draw', count(*) filter (where x.result = 'draw'),
                 'lost', count(*) filter (where x.result = 'lost'))
          from public.machine_entries x where x.user_id = v_user_id),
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
                   'odds_home', mf.home,
                   'odds_draw', mf.draw,
                   'odds_away', mf.away,
                   'result', mf.result,
                   'my_outcome', t.outcome,
                   'their_outcome', case
                     when now() >= s.closes_at and (now() >= f.kickoff_at or mf.result is not null)
                     then public.machine_outcome(mf) end)
                 order by f.kickoff_at, f.id)
          from public.machine_round_fixtures mf
          join public.fixtures f on f.id = mf.fixture_id
          join public.leagues l on l.id = f.league_id
          left join public.machine_tips t
            on t.round_id = mf.round_id and t.fixture_id = mf.fixture_id and t.user_id = v_user_id
         where mf.round_id = r.id))
      from public.machine_rounds r
      cross join lateral (select public.machine_round_closes_at(r.id) as closes_at) s
      cross join lateral public.machine_points(r.id, v_user_id) p
      left join public.machine_entries e on e.round_id = r.id and e.user_id = v_user_id
     order by r.week desc
     limit 1);
end;
$$;

-- Saves or changes the caller's tips on every match of the round. Returns
-- {"status": "saved"} or {"status": "rejected", "reason": ...} with not_found or closed.
create function public.submit_machine_tips(p_round_id uuid, p_tips jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_now timestamptz;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  perform public.check_challenge_tips(p_tips);
  -- Waits for a running settlement, so no tip comes after it.
  perform 1 from public.machine_rounds where id = p_round_id for share;
  if not found or public.app_setting('machine_enabled') = 0 then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  v_now := clock_timestamp();
  if v_now >= public.machine_round_closes_at(p_round_id) then
    return jsonb_build_object('status', 'rejected', 'reason', 'closed');
  end if;
  -- Exactly one tip on each match.
  if (select array_agg((tip ->> 'fixture_id')::bigint order by (tip ->> 'fixture_id')::bigint)
        from jsonb_array_elements(p_tips) as tip)
     is distinct from
     (select array_agg(fixture_id order by fixture_id)
        from public.machine_round_fixtures where round_id = p_round_id) then
    raise exception 'invalid_request' using errcode = '22023';
  end if;

  insert into public.machine_entries (round_id, user_id, submitted_at)
  values (p_round_id, v_user_id, v_now)
  on conflict (round_id, user_id) do nothing;
  insert into public.machine_tips as t (round_id, user_id, fixture_id, outcome, submitted_at)
  select p_round_id, v_user_id, s.fixture_id, s.outcome, v_now
    from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text)
  on conflict (round_id, user_id, fixture_id) do update
    set outcome = excluded.outcome, submitted_at = excluded.submitted_at
    where t.outcome <> excluded.outcome;
  return jsonb_build_object('status', 'saved');
end;
$$;

-- ---------------------------------------------------------------------------
-- Closing
-- ---------------------------------------------------------------------------

-- Records the results and closes the rounds whose matches are all decided. A
-- failing round does not stop the others. Safe to repeat.
create function public.settle_machine_rounds()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_xp integer := public.app_setting('machine_win_xp');
  v_finished integer := 0;
  v_failed integer := 0;
begin
  perform pg_advisory_xact_lock(hashtext('settle_machine_rounds'));
  for v_id in
    select id from public.machine_rounds
     where finished_at is null and now() >= public.machine_round_closes_at(id)
     order by week
  loop
    begin
      perform 1 from public.machine_rounds where id = v_id for update;
      -- Without a tip nobody waits for the results.
      if exists (select 1 from public.machine_entries where round_id = v_id) then
        update public.machine_round_fixtures mf
           set result = x.result
          from (
            select f.id, public.match_result(
                     f,
                     o.original_kickoff_at + make_interval(hours => r.postponed_wait_hours),
                     (select max(t.submitted_at) from public.machine_tips t
                       where t.round_id = v_id and t.fixture_id = f.id)
                   ) as result
              from public.machine_round_fixtures o
              join public.machine_rounds r on r.id = o.round_id
              join public.fixtures f on f.id = o.fixture_id
             where o.round_id = v_id and o.result is null
          ) x
         where mf.round_id = v_id and mf.fixture_id = x.id and x.result is not null;
        continue when exists (
          select 1 from public.machine_round_fixtures where round_id = v_id and result is null);
      end if;

      update public.machine_entries e
         set result = (
           select case when p.mine > p.machine then 'won' when p.mine < p.machine then 'lost' else 'draw' end
             from public.machine_points(e.round_id, e.user_id) p)
       where e.round_id = v_id;
      update public.machine_rounds set finished_at = now() where id = v_id;
      if v_xp > 0 then
        insert into public.xp_ledger (user_id, source, reference_id, amount)
        select e.user_id, 'machine', v_id::text, v_xp
          from public.machine_entries e
         where e.round_id = v_id and e.result = 'won'
         order by e.user_id
        on conflict do nothing;
      end if;
      insert into public.user_events (user_id, type, code, amount, payload)
      select e.user_id, 'machine', e.result, case when e.result = 'won' then nullif(v_xp, 0) end,
             jsonb_build_object('round_id', v_id)
        from public.machine_entries e
       where e.round_id = v_id;
      v_finished := v_finished + 1;
    exception when others then
      v_failed := v_failed + 1;
      raise warning 'machine round % was not closed: % (%)', v_id, sqlerrm, sqlstate;
    end;
  end loop;
  return jsonb_build_object('finished', v_finished, 'failed', v_failed);
end;
$$;

-- Runs even when the other match data is switched off: it has its own switch.
create function public.trigger_predictions_sync()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.predictions_due()) then
    perform public.call_sync_function('{"task": "predictions"}');
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Privileges and schedule
-- ---------------------------------------------------------------------------
revoke all on function
  public.week_fixtures(timestamptz, integer, integer),
  public.open_machine_round(timestamptz),
  public.machine_round_closes_at(uuid),
  public.predictions_due(),
  public.claim_predictions_due(),
  public.save_prediction(bigint, integer, integer, integer),
  public.machine_outcome(public.machine_round_fixtures),
  public.machine_points(uuid, uuid),
  public.get_machine_round(),
  public.submit_machine_tips(uuid, jsonb),
  public.settle_machine_rounds(),
  public.trigger_predictions_sync()
  from public, anon, authenticated, service_role;
grant execute on function
  public.claim_predictions_due(),
  public.save_prediction(bigint, integer, integer, integer)
  to service_role;
grant execute on function
  public.get_machine_round(),
  public.submit_machine_tips(uuid, jsonb)
  to authenticated;

-- Shortly after each download of the matches, like the team round.
select cron.schedule('open-machine-round', '9,39 * * * *', 'select public.open_machine_round()');
select cron.schedule('sync-predictions', '11,41 * * * *', 'select public.trigger_predictions_sync()');
select cron.schedule('settle-machine-rounds', '3-59/5 * * * *', 'select public.settle_machine_rounds()');
