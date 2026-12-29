\echo 'machine games checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('d8000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'machine_game_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('d8000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
CREATE FUNCTION pg_temp.tips(p_tips text) RETURNS jsonb LANGUAGE sql AS $$
  SELECT jsonb_agg(jsonb_build_object(
           'fixture_id', -right(t, 1)::integer,
           'outcome', CASE left(t, 1) WHEN 'h' THEN 'home' WHEN 'd' THEN 'draw' ELSE 'away' END))
    FROM string_to_table(p_tips, ' ') AS t;
$$;
-- Calls a function as a player.
CREATE FUNCTION pg_temp.act(p_key text, p_call text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT ' || p_call INTO v_answer;
  RESET ROLE;
  RETURN v_answer;
END $$;
-- "h1 d2 a3": home on match 1, draw on 2, away on 3.
CREATE FUNCTION pg_temp.start(p_key text, p_tips text, p_request uuid DEFAULT gen_random_uuid()) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.start_machine_game(%L, %L)', p_request, pg_temp.tips(p_tips)));
$$;
-- The fields of the matches in order, "-" for null.
CREATE FUNCTION pg_temp.fields(p_round jsonb, p_field text) RETURNS text LANGUAGE sql AS $$
  SELECT string_agg(coalesce(m ->> p_field, '-'), ' ' ORDER BY (m ->> 'fixture_id')::bigint DESC)
    FROM jsonb_array_elements(p_round -> 'matches') AS m;
$$;

UPDATE public.leagues SET is_enabled = false;
INSERT INTO public.leagues (id, name) VALUES (-1, 'Machine test league');
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
SELECT -n, -1, 2030, now() + interval '1 day', 'NS', 'Home ' || n, 'Away ' || n FROM generate_series(1, 6) AS n;
INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at, synced_at)
SELECT -n, 7, 2, 3.5, 4, now(), now() FROM generate_series(1, 6) AS n;

DO $$
DECLARE
  v_request uuid := gen_random_uuid();
  v_game jsonb;
  v_second jsonb;
  v_id uuid;
BEGIN
  IF has_function_privilege('anon', 'public.start_machine_game(uuid, jsonb)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.get_machine_games()', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.machine_round_to_json(uuid, uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'too many privileges';
  END IF;
  PERFORM pg_temp.expect('starts switched off', public.app_setting('machine_games_enabled')::text, '0');
  UPDATE public.app_settings SET value = 1 WHERE key IN ('machine_enabled', 'home_highlights_enabled');
  PERFORM pg_temp.expect('off', pg_temp.start('a', 'h1 h2 h3') ->> 'reason', 'not_found');
  PERFORM pg_temp.expect('off, no games', pg_temp.act('a', 'public.get_machine_games()')::text, '[]');
  UPDATE public.app_settings SET value = 1 WHERE key = 'machine_games_enabled';
  PERFORM pg_temp.expect('games a day', public.app_setting('machine_games_per_day')::text, '1');

  -- What cannot be started.
  PERFORM pg_temp.expect('two', pg_temp.start('a', 'h1 h2') ->> 'reason', 'wrong_match_count');
  PERFORM pg_temp.expect('six', pg_temp.start('a', 'h1 h2 h3 h4 h5 h6') ->> 'reason', 'wrong_match_count');
  PERFORM pg_temp.expect('twice', pg_temp.start('a', 'h1 h2 a2') ->> 'reason', 'duplicate_fixture');
  UPDATE public.fixtures SET status = '1H' WHERE id = -6;
  PERFORM pg_temp.expect('running match', pg_temp.start('a', 'h1 h2 h6') ->> 'reason', 'matches_unavailable');

  IF NOT pg_temp.act('b', 'public.get_home_highlights()') @> '[{"kind": "do_machine"}]' THEN
    RAISE EXCEPTION 'nobody is told to play';
  END IF;

  -- A game, once for a repeated request.
  v_game := pg_temp.start('a', 'a1 h2 a3', v_request) -> 'game';
  PERFORM pg_temp.expect('repeated', pg_temp.start('a', 'a1 h2 a3', v_request) -> 'game' ->> 'round_id', v_game ->> 'round_id');
  PERFORM pg_temp.expect('counts today', v_game ->> 'started_today', 'true');
  PERFORM pg_temp.expect('one a day', pg_temp.start('a', 'h1 h2 h3') ->> 'reason', 'too_many_games');
  UPDATE public.app_settings SET value = 3 WHERE key = 'machine_games_per_day';
  PERFORM pg_temp.expect('one game', jsonb_array_length(pg_temp.act('a', 'public.get_machine_games()'))::text, '1');
  PERFORM pg_temp.expect('tips', pg_temp.fields(v_game, 'my_outcome'), 'away home away');
  PERFORM pg_temp.expect('the machine keeps its tips', pg_temp.fields(v_game, 'their_outcome'), '- - -');
  PERFORM pg_temp.expect('not the round of the week', pg_temp.act('a', 'public.get_machine_round()')::text, NULL);
  PERFORM pg_temp.expect('not for others', pg_temp.act('b', 'public.get_machine_games()')::text, '[]');
  PERFORM pg_temp.expect('no reminder for others', public.due_reminder(pg_temp.uid('b'), now() + interval '2 hours'), NULL);
  IF pg_temp.act('a', 'public.get_home_highlights()') @> '[{"kind": "do_machine"}]' THEN
    RAISE EXCEPTION 'told to play while playing';
  END IF;
  PERFORM pg_temp.expect('others cannot tip', pg_temp.act('b', format('public.submit_machine_tips(%L, %L)',
    v_game ->> 'round_id', pg_temp.tips('h1 h2 h3'))) ->> 'reason', 'not_found');
  PERFORM pg_temp.expect('changed', pg_temp.act('a', format('public.submit_machine_tips(%L, %L)',
    v_game ->> 'round_id', pg_temp.tips('a1 h2 h3'))) ->> 'status', 'saved');

  -- One prediction for a match, and none again for a second game.
  PERFORM pg_temp.start('b', 'h1 h2 h3');
  PERFORM pg_temp.expect('claimed', (SELECT count(*)::text FROM public.claim_predictions_due()), '3');
  PERFORM public.save_prediction(n, 60, 30, 10) FROM generate_series(-3, -1) AS n;
  v_second := pg_temp.start('a', 'a1 a2 a3') -> 'game';
  UPDATE public.machine_round_fixtures SET prediction_requested_at = now() - interval '2 days';
  PERFORM pg_temp.expect('nothing due', (SELECT count(*)::text FROM public.predictions_due()), '0');
  PERFORM pg_temp.expect('prediction copied', (SELECT count(chance_home)::text FROM public.machine_round_fixtures), '9');
  PERFORM pg_temp.start('a', 'h1 h2 h4');
  PERFORM pg_temp.expect('the missing one', (SELECT string_agg(d::text, ' ') FROM public.predictions_due() d), '-4');
  PERFORM pg_temp.expect('limit', pg_temp.start('a', 'h1 h2 h3') ->> 'reason', 'too_many_games');

  -- The guests win everything: a wins twice, the second win is worth less.
  UPDATE public.fixtures SET kickoff_at = now() - interval '3 hours', status = 'FT', home_goals = 0, away_goals = 1;
  UPDATE public.machine_round_fixtures SET original_kickoff_at = now() - interval '3 hours';
  UPDATE public.machine_tips SET submitted_at = now() - interval '4 hours';
  PERFORM pg_temp.expect('over', public.settle_machine_rounds()::text, '{"failed": 0, "finished": 4}');
  PERFORM pg_temp.expect('over once', public.settle_machine_rounds() ->> 'finished', '0');
  v_id := (v_game ->> 'round_id')::uuid;
  PERFORM pg_temp.expect('results of a', (SELECT string_agg(result, ' ' ORDER BY result) FROM public.machine_entries
                                           WHERE user_id = pg_temp.uid('a')), 'draw won won');
  PERFORM pg_temp.expect('xp', concat_ws(' ', public.total_xp(pg_temp.uid('a')), public.total_xp(pg_temp.uid('b'))), '15 0');
  PERFORM pg_temp.expect('events', (SELECT string_agg(code || coalesce(amount::text, ''), ' ' ORDER BY code, amount)
                                      FROM public.user_events WHERE type = 'machine' AND user_id = pg_temp.uid('a')), 'draw won5 won10');
  PERFORM pg_temp.expect('event leads to the game', (SELECT count(*)::text FROM public.user_events
                                                      WHERE payload ->> 'game_id' = v_id::text), '1');
  PERFORM pg_temp.expect('shown xp', (SELECT string_agg(g ->> 'win_xp', ' ' ORDER BY (g ->> 'win_xp')::integer)
                                        FROM jsonb_array_elements(pg_temp.act('a', 'public.get_machine_games()')) g
                                       WHERE g ->> 'result' = 'won'), '5 10');

  -- With the games of today used up the machine is not offered, though none is running.
  IF pg_temp.act('a', 'public.get_home_highlights()') @> '[{"kind": "do_machine"}]' THEN
    RAISE EXCEPTION 'told to play without a game left';
  END IF;

  -- Two more on the same day: the third win is worth XP, the fourth not. The next one
  -- starts on another day, so it is a first win again.
  UPDATE public.app_settings SET value = 10 WHERE key = 'machine_games_per_day';
  UPDATE public.fixtures SET kickoff_at = now() + interval '1 day', status = 'NS', home_goals = NULL, away_goals = NULL;
  PERFORM pg_temp.start('a', 'a1 a2 a3');
  PERFORM pg_temp.start('a', 'a1 a2 a3');
  v_id := (pg_temp.start('a', 'a1 a2 a3') -> 'game' ->> 'round_id')::uuid;
  UPDATE public.machine_rounds SET created_at = now() - interval '2 days' WHERE id = v_id;
  PERFORM pg_temp.expect('not of today', public.machine_round_to_json(v_id, pg_temp.uid('a')) ->> 'started_today', 'false');
  UPDATE public.fixtures SET kickoff_at = now() - interval '3 hours', status = 'FT', home_goals = 0, away_goals = 1;
  UPDATE public.machine_round_fixtures SET original_kickoff_at = now() - interval '3 hours';
  UPDATE public.machine_tips SET submitted_at = now() - interval '4 hours';
  PERFORM pg_temp.expect('three more', public.settle_machine_rounds()::text, '{"failed": 0, "finished": 3}');
  PERFORM pg_temp.expect('all wins', (SELECT string_agg(win_xp::text, ' ' ORDER BY win_xp) FROM public.machine_rounds r
    JOIN public.machine_entries e ON e.round_id = r.id AND e.result = 'won'), '0 5 5 10 10');
  PERFORM pg_temp.expect('a win of another day', (SELECT win_xp::text FROM public.machine_rounds WHERE id = v_id), '10');
  PERFORM pg_temp.expect('xp of all', public.total_xp(pg_temp.uid('a'))::text, '30');

  -- Gone with the player.
  DELETE FROM auth.users WHERE id = pg_temp.uid('a');
  PERFORM pg_temp.expect('deleted', (SELECT count(*)::text FROM public.machine_rounds), '1');
END;
$$;

ROLLBACK;
\echo 'machine games checks: PASS'
