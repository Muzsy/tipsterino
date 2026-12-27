\echo 'machine checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('d7000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'machine_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('d7000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
CREATE FUNCTION pg_temp.read(p_key text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  v_answer := public.get_machine_round();
  RESET ROLE;
  RETURN v_answer;
END $$;
-- "h1 d2 a3": home on match 1, draw on 2, away on 3. The answer or the error.
CREATE FUNCTION pg_temp.tip(p_key text, p_tips text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE
  v_answer jsonb;
  v_round uuid := (SELECT id FROM public.machine_rounds ORDER BY week DESC LIMIT 1);
  v_tips jsonb := (
    SELECT jsonb_agg(jsonb_build_object(
             'fixture_id', -right(t, 1)::integer,
             'outcome', CASE left(t, 1) WHEN 'h' THEN 'home' WHEN 'd' THEN 'draw' ELSE 'away' END))
      FROM string_to_table(p_tips, ' ') AS t);
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  v_answer := public.submit_machine_tips(v_round, v_tips);
  RESET ROLE;
  RETURN coalesce(v_answer ->> 'reason', v_answer ->> 'status');
EXCEPTION WHEN invalid_parameter_value THEN
  RETURN sqlerrm;
END $$;
-- The fields of the matches in order, "-" for null.
CREATE FUNCTION pg_temp.fields(p_round jsonb, p_field text) RETURNS text LANGUAGE sql AS $$
  SELECT string_agg(coalesce(m ->> p_field, '-'), ' ' ORDER BY (m ->> 'fixture_id')::bigint DESC)
    FROM jsonb_array_elements(p_round -> 'matches') AS m;
$$;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_role text;
  v_object text;
BEGIN
  IF public.app_setting('machine_enabled') <> 0 THEN
    RAISE EXCEPTION 'the machine must start switched off';
  END IF;
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    FOREACH v_object IN ARRAY ARRAY['machine_rounds', 'machine_round_fixtures', 'machine_entries', 'machine_tips'] LOOP
      IF has_table_privilege(v_role, 'public.' || v_object, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE') THEN
        RAISE EXCEPTION '% can access %', v_role, v_object;
      END IF;
    END LOOP;
    FOREACH v_object IN ARRAY ARRAY[
      'week_fixtures(timestamptz, integer, integer)', 'open_machine_round(timestamptz)', 'predictions_due()',
      'claim_predictions_due()', 'save_prediction(bigint, integer, integer, integer)',
      'machine_outcome(public.machine_round_fixtures)', 'machine_points(uuid, uuid)', 'settle_machine_rounds()'
    ] LOOP
      IF has_function_privilege(v_role, 'public.' || v_object, 'EXECUTE') THEN
        RAISE EXCEPTION '% can call %', v_role, v_object;
      END IF;
    END LOOP;
  END LOOP;
  IF has_function_privilege('anon', 'public.get_machine_round()', 'EXECUTE')
     OR has_function_privilege('anon', 'public.submit_machine_tips(uuid, jsonb)', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon can play against the machine';
  END IF;
  IF (SELECT count(*) FROM cron.job WHERE active
        AND jobname IN ('open-machine-round', 'sync-predictions', 'settle-machine-rounds')) <> 3 THEN
    RAISE EXCEPTION 'a scheduled job is missing';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Opening. 2031-01-13 is a Monday, the times are Hungarian.
-- ---------------------------------------------------------------------------
UPDATE public.leagues SET is_enabled = false;
INSERT INTO public.leagues (id, name) VALUES (-1, 'Machine test league');
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
SELECT -n, -1, 2030, '2031-01-18 15:00+01', 'NS', 'Home ' || n, 'Away ' || n FROM generate_series(1, 5) AS n;
INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at, synced_at)
SELECT -n, 7, 2, 3.5, 4, now(), '2031-01-14 05:00+01' FROM generate_series(1, 5) AS n;

DO $$
BEGIN
  IF public.open_machine_round('2031-01-15 12:00+01') IS NOT NULL OR pg_temp.read('a') IS NOT NULL THEN
    RAISE EXCEPTION 'something works while switched off';
  END IF;
  UPDATE public.app_settings SET value = 1 WHERE key = 'machine_enabled';
  IF public.open_machine_round('2031-01-14 09:59+01') IS NOT NULL THEN
    RAISE EXCEPTION 'opened before Tuesday 10:00';
  END IF;
  IF public.open_machine_round('2031-01-14 11:00+01') IS NOT NULL THEN
    RAISE EXCEPTION 'opened with odds the source has not confirmed for 6 hours';
  END IF;
  IF public.open_machine_round('2031-01-14 10:00+01') IS NULL
     OR public.open_machine_round('2031-01-14 10:30+01') IS NOT NULL THEN
    RAISE EXCEPTION 'not opened exactly once in the week';
  END IF;
  PERFORM pg_temp.expect('matches', (SELECT count(*)::text FROM public.machine_round_fixtures), '5');
  DELETE FROM public.machine_rounds;
END;
$$;

-- ---------------------------------------------------------------------------
-- A round on matches 1-4, tomorrow
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_id uuid;
  v_round jsonb;
BEGIN
  UPDATE public.fixtures SET kickoff_at = now() + interval '1 day', synced_at = now() WHERE league_id = -1;
  INSERT INTO public.machine_rounds (week, postponed_wait_hours)
    VALUES (date_trunc('week', now())::date, 48) RETURNING id INTO v_id;
  INSERT INTO public.machine_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at)
  SELECT v_id, id, 2, 3.5, 4, kickoff_at FROM public.fixtures WHERE id BETWEEN -4 AND -1;

  -- Asked for at once, then only after hours.
  PERFORM pg_temp.expect('claimed', (SELECT count(*)::text FROM public.claim_predictions_due()), '4');
  PERFORM pg_temp.expect('claimed again', (SELECT count(*)::text FROM public.claim_predictions_due()), '0');
  PERFORM public.save_prediction(-1, 20, 30, 50), public.save_prediction(-2, 45, 45, 10),
          public.save_prediction(-3, 20, 60, 20);
  UPDATE public.machine_round_fixtures SET prediction_requested_at = now() - interval '4 hours';
  PERFORM pg_temp.expect('only the missing one', (SELECT string_agg(d::text, ' ') FROM public.predictions_due() d), '-4');

  PERFORM pg_temp.expect('incomplete', pg_temp.tip('a', 'h1 h2 h3'), 'invalid_request');
  PERFORM pg_temp.expect('saved', pg_temp.tip('a', 'h1 h2 h3 h4'), 'saved');
  PERFORM pg_temp.expect('changed', pg_temp.tip('a', 'a1 h2 a3 a4'), 'saved');
  PERFORM pg_temp.expect('b', pg_temp.tip('b', 'h1 h2 h3 h4'), 'saved');
  v_round := pg_temp.read('a');
  PERFORM pg_temp.expect('my tips', pg_temp.fields(v_round, 'my_outcome'), 'away home away away');
  PERFORM pg_temp.expect('the machine keeps its tips', pg_temp.fields(v_round, 'their_outcome'), '- - - -');
  PERFORM pg_temp.expect('c did not tip', pg_temp.read('c') ->> 'has_tipped', 'false');

  -- Kickoffs: match 4 is still to come, but nobody can tip any more.
  UPDATE public.fixtures SET kickoff_at = now() - interval '3 hours' WHERE id IN (-1, -2, -3);
  UPDATE public.machine_round_fixtures SET original_kickoff_at = now() - interval '3 hours' WHERE fixture_id IN (-1, -2, -3);
  UPDATE public.machine_tips SET submitted_at = now() - interval '4 hours';
  PERFORM pg_temp.expect('closed', pg_temp.tip('c', 'h1 h2 h3 h4'), 'closed');
  PERFORM public.save_prediction(-1, 90, 5, 5);
  -- Likeliest, equal ones by the odds, the draw, and later the favourite without a prediction.
  PERFORM pg_temp.expect('machine', pg_temp.fields(pg_temp.read('a'), 'their_outcome'), 'away home draw -');

  UPDATE public.fixtures SET status = 'FT', home_goals = 0, away_goals = 1 WHERE id IN (-1, -3);
  UPDATE public.fixtures SET status = 'CANC' WHERE id = -2;
  PERFORM pg_temp.expect('not over', public.settle_machine_rounds() ->> 'finished', '0');
  v_round := pg_temp.read('a');
  PERFORM pg_temp.expect('results so far', pg_temp.fields(v_round, 'result'), 'away void away -');
  PERFORM pg_temp.expect('points so far', concat_ws(' ', v_round ->> 'my_points', v_round ->> 'machine_points'), '8.00 4.00');
  IF NOT EXISTS (SELECT 1 FROM public.awaited_matches WHERE fixture_id = -4) THEN
    RAISE EXCEPTION 'nobody waits for the last result';
  END IF;

  UPDATE public.fixtures SET status = 'FT', home_goals = 1, away_goals = 0, kickoff_at = now() - interval '3 hours' WHERE id = -4;
  PERFORM pg_temp.expect('over', public.settle_machine_rounds()::text, '{"failed": 0, "finished": 1}');
  PERFORM pg_temp.expect('over once', public.settle_machine_rounds() ->> 'finished', '0');
  v_round := pg_temp.read('a');
  PERFORM pg_temp.expect('a', concat_ws(' ', v_round ->> 'my_points', v_round ->> 'machine_points', v_round ->> 'result',
                                        v_round -> 'record' ->> 'won'), '8.00 6.00 won 1');
  PERFORM pg_temp.expect('machine at the end', pg_temp.fields(v_round, 'their_outcome'), 'away home draw home');
  PERFORM pg_temp.expect('b', pg_temp.read('b') ->> 'result', 'lost');
  PERFORM pg_temp.expect('c', pg_temp.read('c') ->> 'result', NULL);
  PERFORM pg_temp.expect('xp', concat_ws(' ', public.total_xp(pg_temp.uid('a')), public.total_xp(pg_temp.uid('b'))), '30 0');
  PERFORM pg_temp.expect('events', (SELECT string_agg(code || coalesce(amount::text, ''), ' ' ORDER BY user_id)
                                      FROM public.user_events WHERE type = 'machine'), 'won30 lost');
END;
$$;

ROLLBACK;
\echo 'machine checks: PASS'
