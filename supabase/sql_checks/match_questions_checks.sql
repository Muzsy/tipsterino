\echo 'match questions checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('d9000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'asked_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('d9000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
-- Runs an expression as a signed-in user.
CREATE FUNCTION pg_temp.run(p_key text, p_sql text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT to_jsonb(' || p_sql || ')' INTO v_answer;
  RESET ROLE;
  RETURN v_answer;
END $$;
CREATE FUNCTION pg_temp.answer(p_key text, p_question bigint, p_answer text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, format('public.answer_match_question(%s, %L)', p_question, p_answer))::text;
$$;
-- The same tip of home on matches 1-3.
CREATE FUNCTION pg_temp.tips() RETURNS text LANGUAGE sql AS $$
  SELECT quote_literal('[{"fixture_id": -1, "outcome": "home"}, {"fixture_id": -2, "outcome": "home"}, {"fixture_id": -3, "outcome": "home"}]') || '::jsonb';
$$;
-- Time passes: every match kicked off p_ago ago, after every tip and answer.
CREATE FUNCTION pg_temp.play(p_ago interval) RETURNS void LANGUAGE sql AS $$
  UPDATE public.fixtures SET status = 'FT', home_goals = 1, away_goals = 0,
         kickoff_at = now() - p_ago, synced_at = now() WHERE league_id = -1;
  UPDATE public.challenge_fixtures SET original_kickoff_at = now() - p_ago;
  UPDATE public.team_round_fixtures SET original_kickoff_at = now() - p_ago;
  UPDATE public.challenge_tips SET submitted_at = now() - p_ago - interval '1 hour';
  UPDATE public.team_tips SET submitted_at = now() - p_ago - interval '1 hour';
  UPDATE public.match_question_answers SET answered_at = now() - p_ago - interval '1 hour';
$$;

INSERT INTO public.leagues (id, name) VALUES (-1, 'Asked test league');
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
SELECT -i, -1, 2026, now() + interval '1 day', 'NS', 'Home ' || i, 'Away ' || i FROM generate_series(1, 4) AS i;
INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at)
SELECT -i, 7, 2, 3.5, 4, now() FROM generate_series(1, 4) AS i;
INSERT INTO public.friends (user_id, friend_id, status) VALUES (pg_temp.uid('a'), pg_temp.uid('b'), 'accepted');

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_role text;
  v_object text;
BEGIN
  IF public.app_setting('match_questions') <> 0 THEN
    RAISE EXCEPTION 'match questions must start switched off';
  END IF;
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    FOREACH v_object IN ARRAY ARRAY['match_questions', 'match_question_answers'] LOOP
      IF has_table_privilege(v_role, 'public.' || v_object, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE') THEN
        RAISE EXCEPTION '% can access %', v_role, v_object;
      END IF;
    END LOOP;
    FOREACH v_object IN ARRAY ARRAY[
      'question_kinds(integer, timestamptz)', 'add_match_questions(uuid, uuid)',
      'match_question_to_json(public.match_questions, uuid)', 'settle_match_questions(uuid, uuid)'
    ] LOOP
      IF has_function_privilege(v_role, 'public.' || v_object, 'EXECUTE') THEN
        RAISE EXCEPTION '% can call %', v_role, v_object;
      END IF;
    END LOOP;
  END LOOP;
  IF has_function_privilege('anon', 'public.answer_match_question(bigint, text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon can answer';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- A challenge
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_answer jsonb;
  v_id uuid;
  v_goals bigint;
  v_corners bigint;
  v_create text := format('public.create_challenge(gen_random_uuid(), %L, %s)', pg_temp.uid('b'), pg_temp.tips());
BEGIN
  v_answer := pg_temp.run('a', v_create);
  PERFORM pg_temp.expect('switched off', v_answer #>> '{challenge,questions}', '[]');
  DELETE FROM public.challenges;

  -- Without details only the goals can be asked, each kind about another match.
  UPDATE public.app_settings SET value = 3 WHERE key = 'match_questions';
  v_answer := pg_temp.run('a', v_create);
  PERFORM pg_temp.expect('kinds', (SELECT string_agg(kind, ' ' ORDER BY kind) FROM public.match_questions),
                         'both_score three_goals');
  PERFORM pg_temp.expect('matches', (SELECT count(DISTINCT fixture_id)::text FROM public.match_questions), '2');
  v_id := (v_answer #>> '{challenge,id}')::uuid;

  -- Fixed questions for the rest: a goal question and one about corners.
  UPDATE public.match_questions SET kind = 'three_goals', fixture_id = -1
   WHERE id = (SELECT min(id) FROM public.match_questions) RETURNING id INTO v_goals;
  UPDATE public.match_questions SET kind = 'more_corners', fixture_id = -2 WHERE id <> v_goals RETURNING id INTO v_corners;

  PERFORM pg_temp.expect('a stranger', pg_temp.answer('c', v_goals, 'no'), 'false');
  PERFORM pg_temp.expect('answer', pg_temp.answer('a', v_goals, 'yes'), 'true');
  PERFORM pg_temp.expect('changed answer', pg_temp.answer('a', v_goals, 'no'), 'true');
  PERFORM pg_temp.expect('b', pg_temp.answer('b', v_goals, 'yes'), 'true');
  PERFORM pg_temp.expect('b, corners', pg_temp.answer('b', v_corners, 'draw'), 'true');
  BEGIN
    PERFORM pg_temp.answer('a', v_corners, 'yes');
    RAISE EXCEPTION 'a wrong option is accepted' USING ERRCODE = 'ZZ001';
  EXCEPTION WHEN invalid_parameter_value THEN RESET ROLE;
  END;
  PERFORM pg_temp.run('b', format('public.submit_challenge_tips(%L, %s)', v_id, pg_temp.tips()));
  v_answer := pg_temp.run('a', format('public.get_challenge(%L)', v_id));
  PERFORM pg_temp.expect('my answers', jsonb_path_query_array(v_answer, '$.questions[*].my_answer')::text, '["no", null]');
  PERFORM pg_temp.expect('hidden answers', jsonb_path_query_array(v_answer, '$.questions[*].their_answer')::text, '[null, null]');

  -- The same tips for both. The corners are not known yet: the challenge waits.
  PERFORM pg_temp.play('3 hours');
  PERFORM pg_temp.expect('late answer', pg_temp.answer('a', v_corners, 'draw'), 'false');
  PERFORM pg_temp.expect('waits', public.settle_challenges() ->> 'finished', '0');
  v_answer := pg_temp.run('a', format('public.get_challenge(%L)', v_id));
  PERFORM pg_temp.expect('running points', concat_ws(' ', v_answer ->> 'my_points', v_answer ->> 'their_points'), '7.00 6.00');
  PERFORM pg_temp.expect('their answers', jsonb_path_query_array(v_answer, '$.questions[*].their_answer')::text, '["yes", "draw"]');

  -- Corners 4-4: b is right too, so it is a draw after all.
  INSERT INTO public.fixture_details (fixture_id, status, statistics, synced_at)
    VALUES (-2, 'FT', '{"home": {"corners": 4}, "away": {"corners": 4}}', now());
  PERFORM pg_temp.expect('over', public.settle_challenges() ->> 'finished', '1');
  v_answer := pg_temp.run('a', format('public.get_challenge(%L)', v_id));
  PERFORM pg_temp.expect('end', concat_ws(' ', v_answer ->> 'my_points', v_answer ->> 'their_points', v_answer ->> 'result'),
                         '7.00 7.00 draw');

  -- Statistics that never come do not hold up the challenge: a wins with the goals.
  DELETE FROM public.fixture_details WHERE fixture_id = -2;
  UPDATE public.match_questions SET status = 'open', correct_answer = NULL;
  UPDATE public.challenge_fixtures SET result = NULL;
  UPDATE public.challenges SET status = 'accepted', closed_at = NULL;
  PERFORM pg_temp.play('7 hours');
  PERFORM public.settle_challenges();
  PERFORM pg_temp.expect('without statistics', (SELECT string_agg(status, ' ' ORDER BY id) FROM public.match_questions), 'settled void');
  PERFORM pg_temp.expect('winner', pg_temp.run('a', format('public.get_challenge(%L)', v_id)) ->> 'result', 'won');

  -- Kicked off before an answer: void for both.
  UPDATE public.match_questions SET status = 'open', correct_answer = NULL;
  UPDATE public.match_question_answers SET answered_at = now() WHERE user_id = pg_temp.uid('a');
  PERFORM public.settle_match_questions(p_challenge_id => v_id);
  PERFORM pg_temp.expect('late kickoff', (SELECT status FROM public.match_questions WHERE id = v_goals), 'void');
END;
$$;

-- ---------------------------------------------------------------------------
-- A team round: a and b in one team, c outside
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_team uuid;
  v_round uuid;
  v_question bigint;
  v_answer jsonb;
BEGIN
  DELETE FROM public.challenges;
  UPDATE public.app_settings SET value = 1 WHERE key IN ('teams_enabled', 'match_questions');
  UPDATE public.fixtures SET status = 'NS', home_goals = NULL, away_goals = NULL, kickoff_at = now() + interval '1 day'
   WHERE league_id = -1;
  INSERT INTO public.teams (name) VALUES ('Asked team') RETURNING id INTO v_team;
  INSERT INTO public.team_members (team_id, user_id, is_captain, joined_at)
  SELECT v_team, pg_temp.uid(k), k = 'a', now() - interval '1 day' FROM unnest(ARRAY['a', 'b']) AS k;
  INSERT INTO public.team_rounds (week, postponed_wait_hours) VALUES (date_trunc('week', now())::date, 48) RETURNING id INTO v_round;
  INSERT INTO public.team_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at)
  SELECT v_round, id, 2, 3.5, 4, kickoff_at FROM public.fixtures WHERE id BETWEEN -3 AND -1;
  PERFORM public.add_match_questions(p_team_round_id => v_round);
  PERFORM public.add_team_match(v_round, v_team);
  UPDATE public.match_questions SET kind = 'three_goals' RETURNING id INTO v_question;

  PERFORM pg_temp.expect('team answer', pg_temp.answer('a', v_question, 'no'), 'true');
  PERFORM pg_temp.expect('without tips', pg_temp.answer('b', v_question, 'no'), 'true');
  PERFORM pg_temp.expect('without a team', pg_temp.answer('c', v_question, 'no'), 'false');
  PERFORM pg_temp.run('a', format('public.submit_team_tips(%L, %s)', v_round, pg_temp.tips()));
  PERFORM pg_temp.play('3 hours');
  PERFORM public.settle_team_rounds();
  -- (3 hits + 1 point) / 3. The answer of b counts nothing without tips.
  v_answer := pg_temp.run('b', 'public.get_team_match()');
  PERFORM pg_temp.expect('team points', v_answer ->> 'my_points', '2.33');
  PERFORM pg_temp.expect('question', v_answer #>> '{questions,0,correct_answer}', 'no');
  IF v_answer -> 'players' @> '[{"nickname": "asked_test_a", "points": 7.00, "hits": 3}]' IS NOT TRUE THEN
    RAISE EXCEPTION 'wrong player: %', v_answer -> 'players';
  END IF;
END;
$$;

ROLLBACK;
\echo 'match questions checks: PASS'
