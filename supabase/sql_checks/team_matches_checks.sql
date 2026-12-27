\echo 'team matches checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('d8000000-0000-0000-0000-0000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;

-- Runs an expression as a signed-in user.
CREATE FUNCTION pg_temp.run(p_key text, p_sql text, p_id uuid DEFAULT NULL, p_json jsonb DEFAULT NULL)
  RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT to_jsonb(' || p_sql || ')' INTO v_answer USING p_id, p_json;
  RESET ROLE;
  RETURN v_answer;
END $$;

-- A team of users "a1", "a2"... named after the letter.
CREATE FUNCTION pg_temp.found(p_letter text, p_count integer) RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_id uuid;
BEGIN
  INSERT INTO auth.users (id, raw_user_meta_data)
  SELECT pg_temp.uid(p_letter || i),
         jsonb_build_object('nickname', 'match_test_' || p_letter || i, 'avatar_key', 'default',
                            'consents', '["adult","terms","privacy"]'::jsonb)
    FROM generate_series(1, p_count) AS i;
  INSERT INTO public.teams (name) VALUES ('Team ' || p_letter) RETURNING id INTO v_id;
  INSERT INTO public.team_members (team_id, user_id, is_captain, joined_at)
  SELECT v_id, pg_temp.uid(p_letter || i), i = 1, now() - interval '1 day' FROM generate_series(1, p_count) AS i;
END $$;
CREATE FUNCTION pg_temp.team(p_letter text) RETURNS uuid LANGUAGE sql AS $$
  SELECT id FROM public.teams WHERE name = 'Team ' || p_letter;
$$;

-- "h1 d2 a3": home on match 1, draw on 2, away on 3.
CREATE FUNCTION pg_temp.tips(p_text text) RETURNS jsonb LANGUAGE sql AS $$
  SELECT coalesce(jsonb_agg(jsonb_build_object(
           'fixture_id', -right(t, 1)::integer,
           'outcome', CASE left(t, 1) WHEN 'h' THEN 'home' WHEN 'd' THEN 'draw' ELSE 'away' END)), '[]')
    FROM string_to_table(p_text, ' ') AS t;
$$;
CREATE FUNCTION pg_temp.tip(p_key text, p_tips text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  v_answer := pg_temp.run(p_key, 'public.submit_team_tips($1, $2)',
                          (SELECT id FROM public.team_rounds ORDER BY week DESC LIMIT 1), pg_temp.tips(p_tips));
  RETURN coalesce(v_answer ->> 'reason', v_answer ->> 'status');
END $$;
CREATE FUNCTION pg_temp.read(p_key text) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, 'public.get_team_match()');
$$;

-- Time passes: the match kicked off 3 hours ago, after every tip.
CREATE FUNCTION pg_temp.play(p_match integer, p_status text, p_home integer, p_away integer) RETURNS void LANGUAGE sql AS $$
  UPDATE public.fixtures SET status = p_status, home_goals = p_home, away_goals = p_away,
         kickoff_at = now() - interval '3 hours', synced_at = now() WHERE id = -p_match;
  UPDATE public.team_round_fixtures SET original_kickoff_at = now() - interval '3 hours' WHERE fixture_id = -p_match;
  UPDATE public.team_tips SET submitted_at = now() - interval '4 hours' WHERE fixture_id = -p_match;
$$;
-- Another week: the last round moves back, and tipping is open again.
CREATE FUNCTION pg_temp.next_week() RETURNS void LANGUAGE sql AS $$
  UPDATE public.team_rounds SET week = week - 7, created_at = created_at - interval '7 days';
  UPDATE public.team_members SET left_at = left_at - interval '7 days' WHERE left_at IS NOT NULL;
  UPDATE public.fixtures SET status = 'NS', home_goals = NULL, away_goals = NULL, synced_at = now(),
         kickoff_at = now() + interval '1 day' WHERE league_id < 0;
$$;
-- A round on matches 1-3 of this week, whatever day it is today.
CREATE FUNCTION pg_temp.open_round() RETURNS uuid LANGUAGE plpgsql AS $$
DECLARE v_id uuid;
BEGIN
  INSERT INTO public.team_rounds (week, postponed_wait_hours)
  VALUES (date_trunc('week', now() AT TIME ZONE 'Europe/Budapest')::date, 48) RETURNING id INTO v_id;
  INSERT INTO public.team_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at)
  SELECT v_id, id, 2, 3.5, 4, kickoff_at FROM public.fixtures WHERE id BETWEEN -3 AND -1;
  PERFORM public.pair_teams(v_id);
  RETURN v_id;
END $$;

INSERT INTO public.leagues (id, name) VALUES (-1, 'Team test league'), (-2, 'Second test league');
UPDATE public.app_settings SET value = 1 WHERE key = 'teams_enabled';

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_role text;
  v_object text;
  v_function regprocedure;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    FOREACH v_object IN ARRAY ARRAY['team_rounds', 'team_round_fixtures', 'team_matches', 'team_match_sides',
                                    'team_entries', 'team_tips', 'awaited_matches'] LOOP
      IF has_table_privilege(v_role, 'public.' || v_object, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE') THEN
        RAISE EXCEPTION '% can access %', v_role, v_object;
      END IF;
    END LOOP;
    FOREACH v_function IN ARRAY ARRAY[
      'public.team_round_scores(uuid)', 'public.team_points(uuid, uuid)', 'public.team_opponent_points(uuid, uuid)',
      'public.open_team_round(timestamptz)', 'public.ensure_team_match(uuid)', 'public.settle_team_rounds()',
      'public.team_match_to_json(public.team_matches, uuid, uuid)', 'public.team_to_json(uuid, uuid)',
      'public.team_match_result(public.team_matches, uuid)', 'public.finish_team_round(uuid)']::regprocedure[] LOOP
      IF has_function_privilege(v_role, v_function, 'EXECUTE') THEN
        RAISE EXCEPTION '% can call %', v_role, v_function;
      END IF;
    END LOOP;
  END LOOP;
  IF has_function_privilege('anon', 'public.get_team_match(uuid)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.list_team_matches(integer, date)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.submit_team_tips(uuid, jsonb)', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon can play for a team';
  END IF;
  IF (SELECT count(*) FROM cron.job WHERE active AND jobname IN ('open-team-round', 'settle-team-rounds')) <> 2 THEN
    RAISE EXCEPTION 'a scheduled job is missing';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Opening: when, with which matches, how teams are paired
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  -- A Monday far from the daylight saving changes; times below are Hungarian.
  v_monday timestamp := '2031-01-13';
  v_id uuid;
  v_sides text;
BEGIN
  -- Friday 20:00 to Sunday: matches 1-4 in one league, 5 and 6 in another.
  INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
  SELECT -i, CASE WHEN i <= 4 THEN -1 ELSE -2 END, 2031,
         (v_monday + interval '4 days 20 hours' + make_interval(hours => i * 6)) AT TIME ZONE 'Europe/Budapest',
         'NS', 'Home ' || i, 'Away ' || i FROM generate_series(1, 6) AS i;
  -- The higher the number, the more open the match.
  INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at, synced_at)
  SELECT -i, 7, 1.5 + i / 10.0, 3.5, 4, now(), v_monday AT TIME ZONE 'Europe/Budapest' + interval '7 days'
    FROM generate_series(1, 6) AS i;

  PERFORM pg_temp.expect('without a team', public.open_team_round(
    (v_monday + interval '2 days') AT TIME ZONE 'Europe/Budapest')::text, NULL);
  PERFORM pg_temp.found('a', 3);
  PERFORM pg_temp.found('b', 5);
  PERFORM pg_temp.found('c', 4);
  PERFORM pg_temp.found('d', 2);
  PERFORM pg_temp.found('e', 3);
  UPDATE public.team_members SET joined_at = now() - interval '30 days' WHERE team_id = pg_temp.team('e');

  PERFORM pg_temp.expect('Tuesday 9:59', public.open_team_round(
    (v_monday + interval '1 day 9 hours 59 minutes') AT TIME ZONE 'Europe/Budapest')::text, NULL);
  UPDATE public.app_settings SET value = 0 WHERE key = 'teams_enabled';
  PERFORM pg_temp.expect('switched off', public.open_team_round(
    (v_monday + interval '2 days') AT TIME ZONE 'Europe/Budapest')::text, NULL);
  UPDATE public.app_settings SET value = 1 WHERE key = 'teams_enabled';

  -- Four matches are not enough on Tuesday, but they are on Friday.
  UPDATE public.fixtures SET status = 'PST' WHERE id IN (-1, -2);
  PERFORM pg_temp.expect('too few on Tuesday', public.open_team_round(
    (v_monday + interval '1 day 10 hours') AT TIME ZONE 'Europe/Budapest')::text, NULL);
  UPDATE public.fixtures SET status = 'NS' WHERE id IN (-1, -2);
  v_id := public.open_team_round((v_monday + interval '1 day 10 hours') AT TIME ZONE 'Europe/Budapest');
  PERFORM pg_temp.expect('chosen matches', (SELECT string_agg((-fixture_id)::text, ' ' ORDER BY -fixture_id)
    FROM public.team_round_fixtures WHERE round_id = v_id), '2 3 4 5 6');
  PERFORM pg_temp.expect('week', (SELECT week::text FROM public.team_rounds), '2031-01-13');
  PERFORM pg_temp.expect('second round of the week', public.open_team_round(
    (v_monday + interval '2 days') AT TIME ZONE 'Europe/Budapest')::text, NULL);
  -- a, b, c are big enough: one pair and one against the field, like d. e rests.
  PERFORM pg_temp.expect('teams', (SELECT string_agg(right(t.name, 1), '' ORDER BY t.name)
    FROM public.team_match_sides s JOIN public.teams t ON t.id = s.team_id), 'abcd');
  PERFORM pg_temp.expect('matches', (SELECT count(*)::text FROM public.team_matches), '3');
  PERFORM pg_temp.expect('d has no pair', (SELECT count(*)::text FROM public.team_match_sides
    WHERE match_id = (SELECT match_id FROM public.team_match_sides WHERE team_id = pg_temp.team('d'))), '1');
  PERFORM pg_temp.expect('notices', (SELECT count(*)::text FROM public.user_events WHERE type = 'team' AND code = 'round'), '14');

  -- Three rounds with three teams: everybody meets everybody.
  DELETE FROM public.team_rounds;
  FOR i IN 1..3 LOOP
    INSERT INTO public.team_rounds (week, postponed_wait_hours) VALUES ('2031-01-13'::date + 7 * i, 48) RETURNING id INTO v_id;
    PERFORM public.pair_teams(v_id);
  END LOOP;
  SELECT string_agg(pair, ' ' ORDER BY pair) INTO v_sides FROM (
    SELECT string_agg(right(t.name, 1), '' ORDER BY t.name) AS pair
      FROM public.team_match_sides s JOIN public.teams t ON t.id = s.team_id
     GROUP BY s.match_id HAVING count(*) = 2) p;
  PERFORM pg_temp.expect('pairs of three weeks', v_sides, 'ab ac bc');

  -- Friday noon: fewer matches will do, but only those three hours away.
  DELETE FROM public.team_rounds;
  UPDATE public.fixtures SET status = 'PST' WHERE id IN (-5, -6);
  UPDATE public.fixtures SET kickoff_at = (v_monday + interval '4 days 14 hours') AT TIME ZONE 'Europe/Budapest' WHERE id = -1;
  v_id := public.open_team_round((v_monday + interval '4 days 12 hours') AT TIME ZONE 'Europe/Budapest');
  PERFORM pg_temp.expect('matches on Friday', (SELECT string_agg((-fixture_id)::text, ' ' ORDER BY -fixture_id)
    FROM public.team_round_fixtures WHERE round_id = v_id), '2 3 4');

  DELETE FROM public.team_rounds;
  DELETE FROM public.user_events WHERE type = 'team';
  DELETE FROM public.teams WHERE name IN ('Team c', 'Team e');
END;
$$;

-- ---------------------------------------------------------------------------
-- The whole way of a match: a (3 members) against b (5 members)
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_answer jsonb;
  v_reader text;
BEGIN
  PERFORM pg_temp.next_week();
  PERFORM pg_temp.open_round();
  v_answer := pg_temp.read('a1');
  IF v_answer @> '{"opponent_kind": "team", "opponent_name": "Team b", "my_points": 0, "their_points": 0,
       "can_tip": true, "result": null, "closed_at": null, "win_xp": 30, "matches": [{"my_outcome": null, "tips": null}]}' IS NOT TRUE
     OR jsonb_array_length(v_answer -> 'players') <> 3 OR jsonb_array_length(v_answer -> 'matches') <> 3 THEN
    RAISE EXCEPTION 'wrong new match: %', v_answer;
  END IF;

  BEGIN
    PERFORM pg_temp.tip('a1', 'h1 h2');
    RAISE EXCEPTION 'incomplete tips are accepted' USING ERRCODE = 'ZZ001';
  EXCEPTION WHEN invalid_parameter_value THEN RESET ROLE;
  END;
  BEGIN
    PERFORM pg_temp.tip('a1', 'h1 h2 h3 d3');
    RAISE EXCEPTION 'two tips on a match are accepted' USING ERRCODE = 'ZZ001';
  EXCEPTION WHEN invalid_parameter_value THEN RESET ROLE;
  END;
  -- Results: 1 home (2.00), 2 draw (3.50), 3 away (4.00).
  PERFORM pg_temp.expect('a1', pg_temp.tip('a1', 'a1 a2 h3'), 'saved');
  PERFORM pg_temp.expect('a1 again', pg_temp.tip('a1', 'h1 d2 h3'), 'saved');  -- 5.50
  PERFORM pg_temp.expect('a2', pg_temp.tip('a2', 'h1 h2 h3'), 'saved');        -- 2.00
  PERFORM pg_temp.expect('b1', pg_temp.tip('b1', 'h1 d2 a3'), 'saved');        -- 9.50
  PERFORM pg_temp.expect('b2', pg_temp.tip('b2', 'a1 h2 h3'), 'saved');        -- 0
  PERFORM pg_temp.expect('b3', pg_temp.tip('b3', 'a1 h2 h3'), 'saved');        -- 0
  PERFORM pg_temp.expect('b4', pg_temp.tip('b4', 'a1 h2 h3'), 'saved');        -- 0

  -- Who tipped is visible inside the team, what they tipped is not.
  FOREACH v_reader IN ARRAY ARRAY['a2', 'a3', 'b1'] LOOP
    IF jsonb_path_exists(pg_temp.read(v_reader), '$.matches[*].tips ? (@ != null)') THEN
      RAISE EXCEPTION '% sees the tips before the kickoff', v_reader;
    END IF;
  END LOOP;
  PERFORM pg_temp.expect('tippers of a', jsonb_path_query_array(pg_temp.read('a3'), '$.players[*] ? (@.has_tipped == true).nickname')::text,
    '["match_test_a1", "match_test_a2"]');

  PERFORM pg_temp.play(1, '1H', NULL, NULL);
  PERFORM pg_temp.expect('late tip', pg_temp.tip('a3', 'h1 d2 a3'), 'closed');
  v_answer := pg_temp.read('a3');
  PERFORM pg_temp.expect('tips on the running match', jsonb_path_query_array(v_answer, '$.matches[*].tips')::text,
    '[[{"outcome": "home", "nickname": "match_test_a1", "avatar_key": "default"}, {"outcome": "home", "nickname": "match_test_a2", "avatar_key": "default"}], null, null]');
  IF v_answer::text ~ 'match_test_b' THEN
    RAISE EXCEPTION 'the members of the opponent are visible';
  END IF;

  PERFORM pg_temp.play(1, 'FT', 1, 0);
  PERFORM pg_temp.play(2, 'FT', 1, 1);
  IF NOT EXISTS (SELECT 1 FROM public.awaited_matches WHERE fixture_id = -3) THEN
    RAISE EXCEPTION 'the results are not asked for';
  END IF;
  PERFORM pg_temp.expect('not over', public.settle_team_rounds()::text, '{"failed": 0, "finished": 0}');
  -- a: (5.50 + 2.00) / 3, b: 5.50 / 4.
  v_answer := pg_temp.read('a1');
  IF v_answer @> '{"my_points": 2.50, "their_points": 1.38, "result": null, "can_tip": false}' IS NOT TRUE
     OR v_answer -> 'players' @> '[{"nickname": "match_test_a1", "points": 5.50, "hits": 2}, {"nickname": "match_test_a3", "points": null}]' IS NOT TRUE THEN
    RAISE EXCEPTION 'wrong running points: %', v_answer;
  END IF;
  PERFORM pg_temp.play(3, 'FT', 0, 2);
  PERFORM pg_temp.expect('over', public.settle_team_rounds()::text, '{"failed": 0, "finished": 1}');
  PERFORM pg_temp.expect('only once', public.settle_team_rounds()::text, '{"failed": 0, "finished": 0}');
  -- b1 has a hit on match 3 as well: 9.50 / 4.
  IF pg_temp.read('a1') @> '{"my_points": 2.50, "their_points": 2.38, "result": "won"}' IS NOT TRUE
     OR pg_temp.read('b5') @> '{"my_points": 2.38, "their_points": 2.50, "result": "lost"}' IS NOT TRUE THEN
    RAISE EXCEPTION 'wrong end: %', pg_temp.read('b5');
  END IF;
  -- XP and a notice only for those who tipped. No TippCoin moved.
  PERFORM pg_temp.expect('XP', (SELECT string_agg(right(user_id::text, 2) || ' ' || amount, ', ' ORDER BY user_id)
    FROM public.xp_ledger WHERE source = 'team_match'), 'a1 30, a2 30');
  PERFORM pg_temp.expect('notices', (SELECT string_agg(right(user_id::text, 2) || ' ' || code || coalesce(' ' || amount, ''), ', ' ORDER BY user_id)
    FROM public.user_events WHERE type = 'team'), 'a1 won 30, a2 won 30, b1 lost, b2 lost, b3 lost, b4 lost');
  IF EXISTS (SELECT 1 FROM public.coins_ledger WHERE user_id = pg_temp.uid('a1')) THEN
    RAISE EXCEPTION 'a team match moved TippCoin';
  END IF;
  PERFORM pg_temp.expect('record', pg_temp.run('b2', 'public.get_team()') ->> 'record',
    '{"won": 0, "draw": 0, "lost": 1, "latest": ["lost"]}');
  -- d never tipped: its match did not happen.
  PERFORM pg_temp.expect('without tips', pg_temp.read('d1')::text, NULL);

  -- An old result survives the account of a player.
  DELETE FROM auth.users WHERE id = pg_temp.uid('a1');
  PERFORM pg_temp.expect('after a deleted account', pg_temp.read('a2') ->> 'my_points', '2.50');
END;
$$;

-- ---------------------------------------------------------------------------
-- Without a pair, changing teams, the task of a successor
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_round uuid;
  v_answer jsonb;
BEGIN
  PERFORM pg_temp.next_week();
  UPDATE public.team_members SET joined_at = now() - interval '30 days' WHERE team_id = pg_temp.team('b');
  UPDATE public.team_tips SET submitted_at = now() - interval '30 days';
  v_round := pg_temp.open_round();
  -- b rests now, so it got no match, until somebody opens the page.
  PERFORM pg_temp.expect('teams with a match', (SELECT string_agg(right(t.name, 1), '' ORDER BY t.name)
    FROM public.team_match_sides s JOIN public.teams t ON t.id = s.team_id WHERE s.round_id = v_round), 'ad');
  PERFORM pg_temp.expect('a woken team', pg_temp.read('b1') ->> 'opponent_kind', 'favourites');
  PERFORM pg_temp.expect('one match only', pg_temp.read('b2') ->> 'opponent_kind', 'favourites');

  -- a3 leaves a for b: cannot play in this round, wherever they tip.
  PERFORM pg_temp.expect('a2', pg_temp.tip('a2', 'h1 d2 a3'), 'saved');
  PERFORM pg_temp.run('a3', 'public.leave_team()');
  INSERT INTO public.team_members (team_id, user_id) VALUES (pg_temp.team('b'), pg_temp.uid('a3'));
  PERFORM pg_temp.expect('changed team', pg_temp.tip('a3', 'h1 h2 h3'), 'next_round');
  PERFORM pg_temp.expect('cannot tip', pg_temp.read('a3') ->> 'can_tip', 'false');
  -- a2 leaves after tipping: the points stay with a, now without members.
  PERFORM pg_temp.run('a2', 'public.leave_team()');
  PERFORM pg_temp.expect('b1', pg_temp.tip('b1', 'h1 h2 h3'), 'saved');
  PERFORM pg_temp.expect('b2', pg_temp.tip('b2', 'h1 d2 h3'), 'saved');
  PERFORM pg_temp.expect('d1', pg_temp.tip('d1', 'h1 h2 d3'), 'saved');

  -- Match 1 home, 2 cancelled, 3 played but tipped too late by b2: void for all.
  PERFORM pg_temp.play(1, 'FT', 3, 1);
  PERFORM pg_temp.play(2, 'CANC', NULL, NULL);
  PERFORM pg_temp.play(3, 'FT', 2, 0);
  UPDATE public.team_tips SET submitted_at = now() - interval '1 hour'
   WHERE round_id = v_round AND fixture_id = -3 AND user_id = pg_temp.uid('b2');
  PERFORM public.settle_team_rounds();
  -- b: 4.00 / 3 against the favourites (2.00), because only two others tipped.
  v_answer := pg_temp.read('b3');
  IF v_answer @> '{"my_points": 1.33, "their_points": 2.00, "opponent_kind": "favourites", "opponent_name": null, "result": "lost"}' IS NOT TRUE THEN
    RAISE EXCEPTION 'wrong end without a pair: %', v_answer;
  END IF;
  -- d: 2.00 / 3 against the average of the three others.
  v_answer := pg_temp.read('d2');
  IF v_answer @> '{"my_points": 0.67, "their_points": 2.00, "opponent_kind": "field", "result": "lost"}' IS NOT TRUE THEN
    RAISE EXCEPTION 'wrong end against the field: %', v_answer;
  END IF;
  PERFORM pg_temp.expect('pages', pg_temp.run('b1',
    '(SELECT jsonb_agg(m -> ''result'') FROM public.list_team_matches() m)')::text, '["lost", "lost"]');
  PERFORM pg_temp.expect('next page', pg_temp.run('b1', format(
    '(SELECT count(*) FROM public.list_team_matches(20, %L) m)', v_answer ->> 'week'))::text, '1');

  -- Nobody tips: the round ends without a match.
  PERFORM pg_temp.next_week();
  v_round := pg_temp.open_round();
  PERFORM pg_temp.play(1, '1H', NULL, NULL);
  IF EXISTS (SELECT 1 FROM public.awaited_matches WHERE fixture_id = -2) THEN
    RAISE EXCEPTION 'results are asked for without a tip';
  END IF;
  PERFORM pg_temp.expect('empty round', public.settle_team_rounds()::text, '{"failed": 0, "finished": 1}');
  PERFORM pg_temp.expect('no match', (SELECT count(*)::text FROM public.team_matches WHERE round_id = v_round), '0');

  -- b2 tipped twice for b, b3 once and later: b2 follows the captain.
  UPDATE public.team_members SET joined_at = now() - interval '1 day' WHERE user_id = pg_temp.uid('b3');
  PERFORM pg_temp.run('b1', 'public.leave_team()');
  PERFORM pg_temp.expect('successor', (SELECT right(user_id::text, 2) FROM public.team_members
    WHERE is_captain AND team_id = pg_temp.team('b')), 'b2');
END;
$$;

ROLLBACK;

\echo 'team matches checks: PASS'
