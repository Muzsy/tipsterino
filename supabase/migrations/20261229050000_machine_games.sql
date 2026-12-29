-- The machine any time: besides the round of the week a player can start a game on
-- 3-5 matches of their own choice. Scored, closed and settled like the weekly round,
-- of which it is a private one.
-- Contract is verified by supabase/sql_checks/machine_games_checks.sql.
-- See docs/core_logic/machine.md.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('machine_games_enabled', 0, 0, 2,
   'Gép elleni játék bármikor, választott meccsekre (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);
insert into public.app_settings (key, value, min_value, max_value, description) values
  ('machine_game_win_xp', 10, 0, 1000, 'Gép elleni választott játék: naponta egy győzelem XP-je'),
  ('machine_games_per_day', 5, 0, 1000, 'Gép elleni választott játék: ennyit indíthat egy játékos 24 óra alatt');

alter table public.machine_rounds
  alter column week drop not null,
  add column user_id uuid references public.profiles (id) on delete cascade,
  add column request_id uuid,
  -- What a win was worth when the game ended: a second win of a day nothing.
  add column win_xp integer,
  add constraint machine_rounds_week_or_player
    check (num_nonnulls(week, user_id) = 1 and num_nulls(user_id, request_id) in (0, 2)),
  add constraint machine_rounds_request_key unique (user_id, request_id);

comment on column public.machine_rounds.user_id is
  'The player of a game on chosen matches. Null for the round of the week, which is for everybody.';

-- ---------------------------------------------------------------------------
-- Predictions
-- ---------------------------------------------------------------------------

-- Each match once, however many games it is in. For a chosen game one prediction is
-- enough, so the calls to the source do not grow with the number of games.
create or replace function public.predictions_due()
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
   group by mf.fixture_id
  having (bool_or(r.week is not null) or bool_or(mf.chance_home is null))
     and coalesce(max(mf.prediction_requested_at), '-infinity') <=
           now() - case when bool_or(r.week is not null and mf.chance_home is null)
                        then interval '3 hours' else interval '12 hours' end
   order by mf.fixture_id;
$$;

create or replace function public.claim_predictions_due()
returns setof bigint
language sql
security definer
set search_path = ''
as $$
  with claimed as (
    update public.machine_round_fixtures
       set prediction_requested_at = now()
     where fixture_id in (select public.predictions_due())
       and round_id in (select id from public.machine_rounds where finished_at is null)
    returning fixture_id
  )
  select distinct fixture_id from claimed;
$$;

-- ---------------------------------------------------------------------------
-- Reading and playing
-- ---------------------------------------------------------------------------

-- A round from the view of a player. The caller checks whose it is.
create function public.machine_round_to_json(p_round_id uuid, p_user_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'round_id', r.id,
    'closes_at', s.closes_at,
    'closed_at', r.finished_at,
    'win_xp', case when r.user_id is null then public.app_setting('machine_win_xp')
                   else coalesce(r.win_xp, public.app_setting('machine_game_win_xp')) end,
    'my_points', p.mine,
    'machine_points', p.machine,
    'has_tipped', e.user_id is not null,
    'result', e.result,
    'record', (
      select jsonb_build_object(
               'won', count(*) filter (where x.result = 'won'),
               'draw', count(*) filter (where x.result = 'draw'),
               'lost', count(*) filter (where x.result = 'lost'))
        from public.machine_entries x where x.user_id = p_user_id),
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
          on t.round_id = mf.round_id and t.fixture_id = mf.fixture_id and t.user_id = p_user_id
       where mf.round_id = r.id))
    from public.machine_rounds r
  cross join lateral (select public.machine_round_closes_at(r.id) as closes_at) s
  cross join lateral public.machine_points(r.id, p_user_id) p
  left join public.machine_entries e on e.round_id = r.id and e.user_id = p_user_id
   where r.id = p_round_id;
$$;

-- The same as before: the latest round of the week.
create or replace function public.get_machine_round()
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
  return public.machine_round_to_json(
    (select r.id from public.machine_rounds r where r.week is not null order by r.week desc limit 1),
    v_user_id);
end;
$$;

-- The caller's games on chosen matches: the running ones and the last ten that are
-- over, the newest first. Empty while switched off.
create function public.get_machine_games()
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
  if public.app_setting('machine_enabled') <> 1 or public.app_setting('machine_games_enabled') <> 1 then
    return '[]'::jsonb;
  end if;
  return coalesce((
    select jsonb_agg(public.machine_round_to_json(g.id, v_user_id)
                     order by g.finished_at desc nulls first, g.created_at desc)
      from (select r.id, r.created_at, r.finished_at
              from public.machine_rounds r
             where r.user_id = v_user_id
             order by r.finished_at desc nulls first, r.created_at desc
             limit 10 + (select count(*) from public.machine_rounds o
                          where o.user_id = v_user_id and o.finished_at is null)) g), '[]'::jsonb);
end;
$$;

-- Starts a game with the caller's tips. Returns {"status": "created", "game": ...} or
-- {"status": "rejected", "reason": ...} with not_found (switched off),
-- wrong_match_count, duplicate_fixture, too_many_games or matches_unavailable.
create function public.start_machine_game(p_request_id uuid, p_tips jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_round_id uuid;
  v_count integer;
  v_min integer := public.app_setting('challenge_min_matches');
  v_max integer := public.app_setting('challenge_max_matches');
  v_limit integer := public.app_setting('machine_games_per_day');
  v_now timestamptz;
  v_closed jsonb;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_request_id is null then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  perform public.check_challenge_tips(p_tips);

  -- One at a time per user, so a repeated request finds what the first created.
  perform pg_advisory_xact_lock(hashtext('start_machine_game'), hashtext(v_user_id::text));
  select id into v_round_id
    from public.machine_rounds where user_id = v_user_id and request_id = p_request_id;
  if found then
    return jsonb_build_object(
      'status', 'created', 'game', public.machine_round_to_json(v_round_id, v_user_id));
  end if;
  if public.app_setting('machine_enabled') <> 1 or public.app_setting('machine_games_enabled') <> 1 then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;

  v_count := jsonb_array_length(p_tips);
  if v_count not between v_min and v_max then
    return jsonb_build_object(
      'status', 'rejected', 'reason', 'wrong_match_count', 'min', v_min, 'max', v_max);
  end if;
  if v_count <> (select count(distinct (tip ->> 'fixture_id')::bigint)
                   from jsonb_array_elements(p_tips) as tip) then
    return jsonb_build_object('status', 'rejected', 'reason', 'duplicate_fixture');
  end if;
  if (select count(*) from public.machine_rounds
       where user_id = v_user_id and created_at > now() - interval '24 hours') >= v_limit then
    return jsonb_build_object('status', 'rejected', 'reason', 'too_many_games', 'limit', v_limit);
  end if;

  -- The same matches as on a ticket. Read after the lock.
  v_now := clock_timestamp();
  select jsonb_agg(s.fixture_id) into v_closed
    from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text)
    left join public.fixtures f on f.id = s.fixture_id
    left join public.leagues l on l.id = f.league_id
    left join public.odds o on o.fixture_id = f.id
   where (l.is_enabled and f.status = 'NS'
          and v_now < f.kickoff_at - make_interval(mins => public.app_setting('bet_close_minutes'))
          and v_now < o.synced_at + make_interval(hours => public.app_setting('odds_stale_hours')))
         is not true;
  if v_closed is not null then
    return jsonb_build_object(
      'status', 'rejected', 'reason', 'matches_unavailable', 'fixture_ids', v_closed);
  end if;

  insert into public.machine_rounds (user_id, request_id, postponed_wait_hours)
  values (v_user_id, p_request_id, public.app_setting('postponed_wait_hours'))
  returning id into v_round_id;
  -- With the prediction another game already has.
  insert into public.machine_round_fixtures
    (round_id, fixture_id, home, draw, away, original_kickoff_at,
     chance_home, chance_draw, chance_away, prediction_requested_at)
  select v_round_id, f.id, o.home, o.draw, o.away, f.kickoff_at,
         p.chance_home, p.chance_draw, p.chance_away, p.prediction_requested_at
    from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text)
    join public.fixtures f on f.id = s.fixture_id
    join public.odds o on o.fixture_id = f.id
    left join lateral (
      select m.chance_home, m.chance_draw, m.chance_away, m.prediction_requested_at
        from public.machine_round_fixtures m
       where m.fixture_id = f.id and m.prediction_requested_at is not null
       order by m.chance_home is null, m.prediction_requested_at desc
       limit 1) p on true;
  insert into public.machine_entries (round_id, user_id, submitted_at)
  values (v_round_id, v_user_id, v_now);
  insert into public.machine_tips (round_id, user_id, fixture_id, outcome, submitted_at)
  select v_round_id, v_user_id, s.fixture_id, s.outcome, v_now
    from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text);
  return jsonb_build_object(
    'status', 'created', 'game', public.machine_round_to_json(v_round_id, v_user_id));
end;
$$;

-- The same as before, and a chosen game only for its player.
create or replace function public.submit_machine_tips(p_round_id uuid, p_tips jsonb)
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
  perform 1 from public.machine_rounds
    where id = p_round_id and (user_id is null or user_id = v_user_id) for share;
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

-- The same as before, with the XP of the chosen games.
create or replace function public.settle_machine_rounds()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_owner uuid;
  v_reference text;
  v_xp integer;
  v_finished integer := 0;
  v_failed integer := 0;
begin
  perform pg_advisory_xact_lock(hashtext('settle_machine_rounds'));
  for v_id in
    select id from public.machine_rounds
     where finished_at is null and now() >= public.machine_round_closes_at(id)
     order by week, created_at
  loop
    begin
      select user_id into v_owner from public.machine_rounds where id = v_id for update;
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
      if v_owner is null then
        v_xp := public.app_setting('machine_win_xp');
        v_reference := v_id::text;
      else
        -- One win a day is worth XP. The reference is the day, so a second cannot be.
        v_reference := 'game:' || public.game_day(now());
        v_xp := case when exists (
                  select 1 from public.xp_ledger x
                   where x.user_id = v_owner and x.source = 'machine' and x.reference_id = v_reference)
                then 0 else public.app_setting('machine_game_win_xp') end;
      end if;
      update public.machine_rounds
         set finished_at = now(), win_xp = case when v_owner is not null then v_xp end
       where id = v_id;
      if v_xp > 0 then
        insert into public.xp_ledger (user_id, source, reference_id, amount)
        select e.user_id, 'machine', v_reference, v_xp
          from public.machine_entries e
         where e.round_id = v_id and e.result = 'won'
         order by e.user_id
        on conflict do nothing;
      end if;
      insert into public.user_events (user_id, type, code, amount, payload)
      select e.user_id, 'machine', e.result, case when e.result = 'won' then nullif(v_xp, 0) end,
             jsonb_build_object('round_id', v_id)
               || case when v_owner is null then '{}'::jsonb else jsonb_build_object('game_id', v_id) end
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

-- ---------------------------------------------------------------------------
-- The same as before, but the games of others are not something to do
-- ---------------------------------------------------------------------------
create or replace function public.get_home_highlights()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_since timestamptz := now() - interval '48 hours';
  v_has_badges boolean;
  v_has_machine boolean;
  v_has_question boolean;
  v_has_teams boolean;
  v_facts jsonb := '[]'::jsonb;
  v_fact jsonb;
  v_team jsonb;
  v_waiting integer;
  v_running integer;
  v_open integer;
  v_open_place text;
  v_hits integer;
  v_streak integer;
  v_question_streak integer := 0;
  v_best numeric;
  v_xp bigint;
  v_level integer;
  v_level_part numeric;
  v_badge_code text;
  v_badge_missing bigint;
  v_badge_part numeric;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.app_setting('home_highlights_enabled') <> 1 then
    return '[]'::jsonb;
  end if;
  v_has_badges := public.app_setting('badges_enabled') = 1;
  v_has_machine := public.app_setting('machine_enabled') = 1;
  v_has_question := public.app_setting('daily_question_enabled') = 1;
  v_has_teams := public.app_setting('teams_enabled') = 1;

  -- 1. Happening now, the games with others first.
  select count(*) filter (where c.status = 'invited' and p.joined_at is null
                            and now() < public.challenge_closes_at(c.id)),
         count(*) filter (where c.status = 'accepted')
    into v_waiting, v_running
    from public.challenge_participants p
    join public.challenges c on c.id = p.challenge_id
   where p.user_id = v_user_id and c.closed_at is null;

  if v_has_teams then
    -- Once the first match has a result, and while the team is not behind.
    select public.team_match_result(m, s.team_id) into v_team
      from public.team_members b
      join public.team_match_sides s on s.team_id = b.team_id
      join public.team_matches m on m.id = s.match_id and m.finished_at is null
     where b.user_id = v_user_id and b.left_at is null
       and exists (select 1 from public.team_round_fixtures f
                    where f.round_id = s.round_id and f.result <> 'void')
     limit 1;
  end if;

  -- The place is where the app opens them.
  select count(distinct o.fixture_id), min(o.place) into v_open, v_open_place
    from (
      select t.fixture_id, '1_tickets' as place
        from public.tickets k join public.ticket_tips t on t.ticket_id = k.id
       where k.user_id = v_user_id and k.status = 'open' and t.status = 'open'
      union all
      select t.fixture_id, '3_machine'
        from public.machine_entries e
        join public.machine_tips t on t.round_id = e.round_id and t.user_id = e.user_id
        join public.machine_round_fixtures m on m.round_id = t.round_id and m.fixture_id = t.fixture_id
       where e.user_id = v_user_id and v_has_machine and e.result is null and m.result is null
      union all
      select t.fixture_id, '2_team'
        from public.team_entries e
        join public.team_tips t on t.round_id = e.round_id and t.user_id = e.user_id
        join public.team_round_fixtures m on m.round_id = t.round_id and m.fixture_id = t.fixture_id
       where e.user_id = v_user_id and v_has_teams and m.result is null
    ) o;

  if v_waiting > 0 then
    v_facts := v_facts || jsonb_build_object('kind', 'challenges_waiting', 'value', v_waiting);
  elsif (v_team ->> 'my_points')::numeric > 0
        and (v_team ->> 'my_points')::numeric >= (v_team ->> 'their_points')::numeric then
    v_facts := v_facts || jsonb_build_object(
      'kind', 'team_score', 'value', v_team -> 'my_points', 'other', v_team -> 'their_points');
  elsif v_running > 0 then
    v_facts := v_facts || jsonb_build_object('kind', 'challenges_running', 'value', v_running);
  elsif v_open > 0 then
    v_facts := v_facts || jsonb_build_object(
      'kind', 'open_tips', 'value', v_open, 'code', substr(v_open_place, 3));
  end if;

  -- 2. A success of the last two days, a game with others before a ticket.
  select s.fact into v_fact
    from (
      select 1 as place, c.closed_at as at,
             jsonb_build_object('kind', 'challenge_won', 'id', c.id) as fact
        from public.challenge_participants p
        join public.challenges c on c.id = p.challenge_id and c.winner_side = p.side
       where p.user_id = v_user_id and c.closed_at > v_since
      union all
      select 1, r.finished_at, jsonb_build_object('kind', 'team_won')
        from public.team_entries e
        join public.team_match_sides s on s.round_id = e.round_id and s.team_id = e.team_id
        join public.team_matches m on m.id = s.match_id and m.winner_side = s.side
        join public.team_rounds r on r.id = e.round_id
       where e.user_id = v_user_id and v_has_teams and r.finished_at > v_since
      union all
      select 1, r.finished_at, jsonb_build_object('kind', 'machine_won')
        from public.machine_entries e
        join public.machine_rounds r on r.id = e.round_id
       where e.user_id = v_user_id and v_has_machine and e.result = 'won' and r.finished_at > v_since
      union all
      select 2, b.earned_at, jsonb_build_object('kind', 'badge_earned', 'code', b.badge_code)
        from public.user_badges b
       where b.user_id = v_user_id and v_has_badges and b.earned_at > v_since
      union all
      select 3, k.settled_at, jsonb_build_object('kind', 'ticket_won', 'value', k.payout, 'id', k.id)
        from public.tickets k
       where k.user_id = v_user_id and k.status = 'won' and k.settled_at > v_since
    ) s
   order by s.place, s.at desc
   limit 1;
  if v_fact is not null then
    v_facts := v_facts || v_fact;
  end if;

  -- 3. A streak, the longer one.
  with decided as (
    select d.*, count(*) filter (where not d.is_hit)
             over (order by d.kickoff_at desc, d.fixture_id desc) as misses_since
      from public.decided_tips(v_user_id) d
  )
  select count(*) filter (where is_hit), count(*) filter (where misses_since = 0),
         max(odds) filter (where is_hit)
    into v_hits, v_streak, v_best
    from decided;
  if v_has_question then
    v_question_streak := public.daily_question_streak(v_user_id);
  end if;
  if greatest(v_streak, v_question_streak) >= 2 then
    v_facts := v_facts || case when v_streak >= v_question_streak
      then jsonb_build_object('kind', 'hit_streak', 'value', v_streak)
      else jsonb_build_object('kind', 'question_streak', 'value', v_question_streak) end;
  end if;

  -- 4. Close to a level or to a badge, the closer one.
  v_xp := public.total_xp(v_user_id);
  v_level := public.xp_level(v_xp);
  v_level_part := (v_xp - public.xp_for_level(v_level))::numeric
                  / (public.xp_for_level(v_level + 1) - public.xp_for_level(v_level));
  if v_has_badges then
    select b.code, b.threshold - g.progress as missing, g.progress::numeric / b.threshold as part
      into v_badge_code, v_badge_missing, v_badge_part
      from public.badges b
      cross join lateral (select public.badge_progress(b, v_user_id) as progress) g
     where b.is_enabled
       and (b.requires_setting is null or public.app_setting(b.requires_setting) = 1)
       and g.progress < b.threshold and g.progress >= 0.7 * b.threshold
       and not exists (select 1 from public.user_badges u
                        where u.user_id = v_user_id and u.badge_code = b.code)
     order by part desc, b.sort_order
     limit 1;
  end if;
  if v_badge_part >= v_level_part then
    v_facts := v_facts || jsonb_build_object(
      'kind', 'badge_near', 'value', v_badge_missing, 'code', v_badge_code);
  elsif v_level_part >= 0.7 then
    v_facts := v_facts || jsonb_build_object(
      'kind', 'level_near', 'value', public.xp_for_level(v_level + 1) - v_xp, 'other', v_level + 1);
  end if;

  -- 5. Lasting facts in a new order every day, so that the card changes.
  select v_facts || coalesce(jsonb_agg(jsonb_build_object('kind', l.kind, 'value', l.value)
                                       order by md5(l.kind || public.game_day(now())::text)), '[]'::jsonb)
    into v_facts
    from (
      select 'best_odds' as kind, v_best as value
      union all
      select 'hits', nullif(v_hits, 0)
      union all
      select 'challenge_wins', nullif(count(*), 0)
        from public.challenge_participants p
        join public.challenges c on c.id = p.challenge_id and c.winner_side = p.side
       where p.user_id = v_user_id
      union all
      select 'machine_wins', nullif(count(*), 0)
        from public.machine_entries e
       where e.user_id = v_user_id and v_has_machine and e.result = 'won'
      union all
      select 'badges', nullif(count(*), 0)
        from public.user_badges b where b.user_id = v_user_id and v_has_badges
    ) l
   where l.value is not null;

  -- 6. Things to do, for who has little to show yet.
  if v_has_machine and (exists (
       select 1 from public.machine_rounds r
        where r.week is not null and r.finished_at is null and now() < public.machine_round_closes_at(r.id)
          and not exists (select 1 from public.machine_entries e
                           where e.round_id = r.id and e.user_id = v_user_id))
     or public.app_setting('machine_games_enabled') = 1 and not exists (
       select 1 from public.machine_rounds r where r.user_id = v_user_id and r.finished_at is null)) then
    v_facts := v_facts || '{"kind": "do_machine"}'::jsonb;
  end if;
  if not exists (select 1 from public.friends f
                  where f.status = 'accepted' and v_user_id in (f.user_id, f.friend_id)) then
    v_facts := v_facts || '{"kind": "do_friend"}'::jsonb;
  elsif v_running + v_waiting = 0 then
    v_facts := v_facts || '{"kind": "do_challenge"}'::jsonb;
  end if;
  -- Always true, so there are three for everybody.
  return v_facts || '[{"kind": "do_tip"}, {"kind": "do_task"}]'::jsonb;
end;
$$;

create or replace function public.due_reminder(p_user_id uuid, p_now timestamptz default now())
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select x.code
    from (
      select 1 as rank, 'team_match' as code
        from public.team_members m
        join public.team_match_sides s on s.team_id = m.team_id
        join public.team_rounds r on r.id = s.round_id
        cross join lateral (select public.team_round_closes_at(r.id) as at) c
       where m.user_id = p_user_id and m.left_at is null and r.finished_at is null
         and public.app_setting('teams_enabled') = 1
         and p_now >= c.at - interval '24 hours' and p_now < c.at
         and public.can_tip_for_team(r.id, m.team_id, p_user_id)
         and not exists (select 1 from public.team_entries e where e.round_id = r.id and e.user_id = p_user_id)
      union all
      select 2, 'machine'
        from public.machine_rounds r
        cross join lateral (select public.machine_round_closes_at(r.id) as at) c
       where r.week is not null and r.finished_at is null
         and public.setting_on_for('machine_enabled', p_user_id)
         and p_now >= c.at - interval '24 hours' and p_now < c.at
         and not exists (select 1 from public.machine_entries e where e.round_id = r.id and e.user_id = p_user_id)
      union all
      select 3, 'daily_question'
        from public.daily_questions q
       where q.status = 'open'
         and public.setting_on_for('daily_question_enabled', p_user_id)
         and p_now >= q.closes_at - interval '3 hours' and p_now < q.closes_at
         and not exists (
           select 1 from public.daily_question_answers a where a.question_id = q.id and a.user_id = p_user_id)
    ) x
   order by x.rank
   limit 1;
$$;

revoke all on function
  public.machine_round_to_json(uuid, uuid),
  public.get_machine_games(),
  public.start_machine_game(uuid, jsonb)
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_machine_games(),
  public.start_machine_game(uuid, jsonb)
  to authenticated;
