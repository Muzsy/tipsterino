\echo 'more or less checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('da000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'moreless_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c', 'd']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('da000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
-- Calls a function as a player.
CREATE FUNCTION pg_temp.act(p_key text, p_call text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT to_jsonb(' || p_call || ')' INTO v_answer;
  RESET ROLE;
  RETURN v_answer;
END $$;
CREATE FUNCTION pg_temp.start(p_key text, p_friends text DEFAULT '', p_league integer DEFAULT NULL,
                              p_request uuid DEFAULT gen_random_uuid()) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.start_more_less_game(%L, %L::uuid[], %L)', p_request,
    (SELECT coalesce(array_agg(pg_temp.uid(f)), '{}') FROM regexp_split_to_table(p_friends, '') f WHERE f <> ''), p_league));
$$;
CREATE FUNCTION pg_temp.invited(p_key text, p_id text, p_accept boolean) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.answer_more_less_invitation(%L, %L)', p_id, p_accept));
$$;
CREATE FUNCTION pg_temp.go(p_key text, p_id text) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.continue_more_less_game(%L)', p_id));
$$;
CREATE FUNCTION pg_temp.get(p_key text, p_id text) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.get_more_less_game(%L)', p_id));
$$;
-- Answers a question right or wrong.
CREATE FUNCTION pg_temp.say(p_key text, p_id text, p_turn integer, p_is_right boolean, p_captain boolean DEFAULT false)
RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.answer_more_less_question(%L, %s, %L, %L)', p_id, p_turn,
    CASE WHEN (public.more_less_right_answer(p_id::uuid, p_turn) = 'more') = p_is_right THEN 'more' ELSE 'less' END, p_captain));
$$;
CREATE FUNCTION pg_temp.events(p_key text, p_id text) RETURNS text LANGUAGE sql AS $$
  SELECT string_agg(code || coalesce('+' || amount, ''), ' ' ORDER BY created_at, code) FROM public.user_events
   WHERE user_id = pg_temp.uid(p_key) AND type = 'more_less' AND payload ->> 'game_id' = p_id;
$$;

INSERT INTO public.friends (user_id, friend_id, status)
SELECT pg_temp.uid('a'), pg_temp.uid(f), 'pending' FROM unnest(ARRAY['b', 'c', 'd']) f;
UPDATE public.friends SET status = 'accepted' WHERE user_id = pg_temp.uid('a');

UPDATE public.leagues SET is_enabled = false;
INSERT INTO public.leagues (id, name) VALUES (990001, 'Check League'), (990002, 'New League');
-- Twelve clubs; `played` decides whether the season is far enough.
CREATE FUNCTION pg_temp.standings(p_played integer) RETURNS jsonb LANGUAGE sql AS $$
  SELECT jsonb_agg(jsonb_build_object('club_id', 990000 + n, 'club', 'Club ' || n, 'played', p_played, 'won', n, 'drawn', n % 6,
           'lost', 13 - n, 'goals_for', 10 + 2 * n, 'goals_against', 40 - n, 'points', 3 * n + n % 6,
           'home_goals', 5 + n, 'away_goals', 5 + n, 'home_won', n / 2, 'away_won', (n + 1) / 2))
    FROM generate_series(1, 12) n;
$$;

DO $$
DECLARE
  v_name text;
  v_request uuid := gen_random_uuid();
  v_answer jsonb;
  v_game jsonb;
  v_id text;
  v_turn integer;
  v_topics text[] := '{}';
  v_known integer;
BEGIN
  FOREACH v_name IN ARRAY ARRAY['get_more_less_games()', 'get_more_less_game(uuid)', 'get_more_less_options()',
    'start_more_less_game(uuid, uuid[], integer)', 'answer_more_less_invitation(uuid, boolean)',
    'continue_more_less_game(uuid)', 'answer_more_less_question(uuid, integer, text, boolean)'] LOOP
    IF has_function_privilege('anon', 'public.' || v_name, 'EXECUTE')
       OR NOT has_function_privilege('authenticated', 'public.' || v_name, 'EXECUTE') THEN
      RAISE EXCEPTION 'wrong privileges on %', v_name;
    END IF;
  END LOOP;
  FOREACH v_name IN ARRAY ARRAY['more_less_right_answer(uuid, integer)', 'more_less_values(integer, boolean, text)',
    'draw_more_less_round(uuid, integer)', 'finish_more_less(uuid, integer)', 'claim_previous_tables_due()',
    'leagues_due_for_previous_table()'] LOOP
    IF has_function_privilege('authenticated', 'public.' || v_name, 'EXECUTE') THEN
      RAISE EXCEPTION 'too many privileges on %', v_name;
    END IF;
  END LOOP;
  FOREACH v_name IN ARRAY ARRAY['more_less_games', 'more_less_players', 'more_less_rounds', 'more_less_answers', 'previous_league_tables'] LOOP
    IF has_table_privilege('authenticated', 'public.' || v_name, 'SELECT') THEN
      RAISE EXCEPTION 'too many privileges on %', v_name;
    END IF;
  END LOOP;

  PERFORM pg_temp.expect('starts switched off', public.app_setting('more_less_enabled')::text, '0');
  PERFORM pg_temp.expect('off', pg_temp.start('a') ->> 'reason', 'not_found');
  UPDATE public.app_settings SET value = 1 WHERE key IN ('more_less_enabled', 'shop_enabled', 'match_data_enabled');
  PERFORM pg_temp.expect('no tables', pg_temp.start('a') ->> 'reason', 'no_data');
  PERFORM pg_temp.expect('nothing is left of it', (SELECT count(*) FROM public.more_less_games)::text, '0');

  INSERT INTO public.league_tables (league_id, season, standings, synced_at)
  VALUES (990001, 2026, pg_temp.standings(20), now()), (990002, 2026, pg_temp.standings(2), now());
  -- What is missing is asked for once a week, also when no table of this season is due.
  UPDATE public.leagues SET table_requested_at = now();
  CREATE TEMP TABLE sync_calls (body jsonb) ON COMMIT DROP;
  GRANT ALL ON sync_calls TO PUBLIC;
  CREATE OR REPLACE FUNCTION public.call_sync_function(p_body jsonb) RETURNS bigint LANGUAGE sql
    AS 'INSERT INTO pg_temp.sync_calls VALUES (p_body) RETURNING 1::bigint';
  PERFORM public.trigger_match_data_sync();
  PERFORM pg_temp.expect('tables are asked for', (SELECT count(*) FROM sync_calls WHERE body ->> 'task' = 'tables')::text, '1');
  PERFORM pg_temp.expect('the seasons before', (SELECT string_agg(league_id || ' ' || season, ', ' ORDER BY league_id)
    FROM public.claim_previous_tables_due()), '990001 2025, 990002 2025');
  PERFORM pg_temp.expect('asked for', (SELECT count(*) FROM public.claim_previous_tables_due())::text, '0');
  PERFORM public.trigger_match_data_sync();
  PERFORM pg_temp.expect('not again', (SELECT count(*) FROM sync_calls WHERE body ->> 'task' = 'tables')::text, '1');
  PERFORM pg_temp.expect('only with enough matches', (pg_temp.act('a', 'public.get_more_less_options()') -> 'leagues')::text,
                         '[{"id": 990001, "name": "Check League"}]');
  PERFORM pg_temp.expect('too few numbers', public.more_less_values(990001, false, 'last5_goals')::text, NULL);

  -- Against the machine: one question after the other, the numbers only after the answer.
  v_answer := pg_temp.start('a', '', NULL, v_request);
  v_game := v_answer -> 'game';
  v_id := v_game ->> 'id';
  PERFORM pg_temp.expect('repeated', pg_temp.start('a', '', NULL, v_request) -> 'game' ->> 'id', v_id);
  PERFORM pg_temp.expect('two left', pg_temp.act('a', 'public.get_more_less_options()') ->> 'machine_left', '2');
  PERFORM pg_temp.expect('nobody else sees it', pg_temp.get('b', v_id)::text, NULL);
  PERFORM pg_temp.expect('nobody else plays it', pg_temp.say('b', v_id, 1, true) ->> 'reason', 'not_found');
  FOR v_turn IN 1..10 LOOP
    v_known := (v_turn - 1) % 5 + 1;
    PERFORM pg_temp.expect('clubs in turn ' || v_turn,
      jsonb_array_length(v_game -> 'rounds' -> ((v_turn - 1) / 5) -> 'items')::text, (v_known + 1)::text);
    IF v_game -> 'rounds' -> ((v_turn - 1) / 5) -> 'items' -> v_known ? 'value'
       OR NOT v_game -> 'rounds' -> ((v_turn - 1) / 5) -> 'items' -> (v_known - 1) ? 'value' THEN
      RAISE EXCEPTION 'wrong numbers are told: %', v_game -> 'rounds';
    END IF;
    -- The armband counts once a half.
    v_game := pg_temp.say('a', v_id, v_turn, true, true) -> 'game';
    PERFORM pg_temp.expect('goals of turn ' || v_turn,
      (SELECT e ->> 'goals' FROM jsonb_array_elements(v_game -> 'answers') e
        WHERE e ->> 'turn' = v_turn::text AND e ->> 'seat' = '1'), CASE WHEN v_turn IN (1, 6) THEN '2' ELSE '1' END);
    PERFORM pg_temp.expect('a repeated answer', (pg_temp.say('a', v_id, v_turn, false) -> 'game' -> 'answers')::text,
                           (v_game -> 'answers')::text);
  END LOOP;
  -- Only a perfect machine gets that far.
  IF v_game ->> 'status' = 'playing' THEN
    FOR v_turn IN 11..15 LOOP
      EXIT WHEN v_game ->> 'status' <> 'playing';
      v_game := pg_temp.say('a', v_id, v_turn, true, true) -> 'game';
      PERFORM pg_temp.expect('no armband after a draw',
        (SELECT count(*) FROM public.more_less_answers WHERE game_id = v_id::uuid AND turn > 10 AND is_captain)::text, '0');
    END LOOP;
  ELSE
    PERFORM pg_temp.expect('won', v_game ->> 'result', 'won');
    PERFORM pg_temp.expect('XP', v_game ->> 'xp', '5');
  END IF;
  PERFORM pg_temp.expect('finished', v_game ->> 'status', 'finished');
  PERFORM pg_temp.expect('no news about the machine', pg_temp.events('a', v_id), NULL);
  PERFORM pg_temp.expect('TippDuck', pg_temp.act('a', format('public.get_shop_reward(''more_less'', %L)', v_id))::text, '1');
  -- The three games of the week are shared with the penalty duels.
  PERFORM pg_temp.expect('one limit', (SELECT count(*) FROM public.shop_ledger
    WHERE user_id = pg_temp.uid('a') AND type = 'more_less')::text, '1');
  UPDATE public.app_settings SET value = 1 WHERE key = 'shop_penalties_per_week';
  PERFORM pg_temp.expect('shared', public.shop_limit_reached(pg_temp.uid('a'), 'penalty', now())::text, 'true');

  -- Everything here happens at the same moment, but the last game is looked for.
  UPDATE public.more_less_games SET created_at = created_at - interval '2 seconds';
  PERFORM pg_temp.start('a');
  UPDATE public.more_less_games SET created_at = created_at - interval '1 second';
  PERFORM pg_temp.expect('the third', pg_temp.start('a') ->> 'status', 'created');
  PERFORM pg_temp.expect('three a day', pg_temp.start('a') ->> 'reason', 'too_many_games');
  -- Two halves of a game, and two games after each other, have different topics.
  PERFORM pg_temp.expect('topics', (
    SELECT count(DISTINCT r.topic)::text FROM public.more_less_rounds r WHERE r.round < 3
       AND r.game_id IN (SELECT id FROM public.more_less_games ORDER BY created_at DESC LIMIT 2)), '4');
END $$;

-- The questions: no equal neighbours, no pair from before, harder at the end.
DO $$
DECLARE
  v_values jsonb := public.more_less_values(990001, false, 'goals_for');
  v_chain jsonb;
  v_first integer := 0;
  v_last integer := 0;
  v_gap integer;
BEGIN
  FOR i IN 1..60 LOOP
    v_chain := public.more_less_chain(v_values, ARRAY['990001-990002', '990005-990006']);
    PERFORM pg_temp.expect('six different ones', (SELECT count(DISTINCT e -> 'id') FROM jsonb_array_elements(v_chain) e)::text, '6');
    FOR n IN 0..4 LOOP
      v_gap := abs((v_chain -> n ->> 'value')::integer - (v_chain -> (n + 1) ->> 'value')::integer);
      IF v_gap = 0 OR public.more_less_pair(v_chain -> n, v_chain -> (n + 1)) IN ('990001-990002', '990005-990006') THEN
        RAISE EXCEPTION 'wrong pair in %', v_chain;
      END IF;
      v_first := v_first + CASE WHEN n = 0 THEN v_gap ELSE 0 END;
      v_last := v_last + CASE WHEN n = 4 THEN v_gap ELSE 0 END;
    END LOOP;
  END LOOP;
  IF v_first <= v_last THEN
    RAISE EXCEPTION 'the questions do not get harder: % then %', v_first, v_last;
  END IF;
  PERFORM pg_temp.expect('every pair was seen', public.more_less_chain(v_values, (
    SELECT array_agg(public.more_less_pair(a, b)) FROM jsonb_array_elements(v_values) a, jsonb_array_elements(v_values) b))::text, NULL);

  -- Early in the season it asks about the one before.
  INSERT INTO public.previous_league_tables (league_id, season, standings, synced_at)
  VALUES (990002, 2025, pg_temp.standings(33), now());
  PERFORM pg_temp.expect('the season before', pg_temp.start('b', '', 990002) -> 'game' ->> 'is_previous', 'true');
  PERFORM pg_temp.expect('the league that was asked for',
    (SELECT string_agg(DISTINCT league_name, ',') FROM public.more_less_rounds r JOIN public.more_less_games g ON g.id = r.game_id
      WHERE g.created_by = pg_temp.uid('b')), 'New League');
END $$;

-- Friends who are not here play later, one by one.
DO $$
DECLARE
  v_id text;
  v_game jsonb;
BEGIN
  UPDATE public.app_settings SET value = 1 WHERE key = 'push_enabled';
  INSERT INTO public.push_subscriptions (endpoint, user_id, p256dh, auth, locale)
  VALUES ('https://push.example/more-less', pg_temp.uid('b'), repeat('p', 87), repeat('a', 22), 'hu');
  PERFORM pg_temp.expect('not a friend', pg_temp.start('b', 'c') ->> 'reason', 'not_friends');
  v_game := pg_temp.start('a', 'bcd') -> 'game';
  v_id := v_game ->> 'id';
  PERFORM pg_temp.expect('starts alone', concat_ws(' ', v_game ->> 'status', v_game ->> 'is_live', v_game -> 'current' ->> 'is_paused'),
                         'playing false true');
  PERFORM pg_temp.expect('no clubs before it is asked for', (v_game -> 'rounds' -> 0 -> 'items')::text, '[]');
  PERFORM pg_temp.expect('an answer before the question', (pg_temp.say('a', v_id, 1, true) -> 'game' -> 'answers')::text, '[]');
  PERFORM pg_temp.expect('invited', pg_temp.events('b', v_id), 'invited');
  PERFORM pg_temp.expect('push', (SELECT concat_ws(' ', p ->> 'kind', p ->> 'code', p ->> 'nickname', p ->> 'id' = v_id)
                                    FROM public.claim_pushes() p WHERE p ->> 'kind' = 'more_less'), 'more_less invited moreless_a t');
  PERFORM pg_temp.expect('one at a time', pg_temp.start('a', 'b') ->> 'reason', 'already_open');
  PERFORM pg_temp.expect('nothing before accepting', (pg_temp.get('b', v_id) -> 'rounds')::text, '[]');
  PERFORM pg_temp.expect('in the list', jsonb_array_length(pg_temp.act('b', 'public.get_more_less_games()') )::text, '2');

  FOR v_turn IN 1..10 LOOP
    v_game := pg_temp.go('a', v_id) -> 'game';
    PERFORM pg_temp.expect('two clubs', (v_game -> 'current' ->> 'is_paused') || ' ' || ((v_game -> 'current' ->> 'ms_left')::integer > 9000), 'false true');
    v_game := pg_temp.say('a', v_id, v_turn, v_turn <= 6) -> 'game';
  END LOOP;
  PERFORM pg_temp.expect('done, not over', concat_ws(' ', v_game ->> 'my_status', v_game ->> 'status', v_game ->> 'result'), 'done playing');

  -- The next one sees what the first said, but only after answering too.
  PERFORM pg_temp.invited('b', v_id, true);
  v_game := pg_temp.go('b', v_id) -> 'game';
  PERFORM pg_temp.expect('no answers yet', (v_game -> 'answers')::text, '[]');
  v_game := pg_temp.say('b', v_id, 1, true, true) -> 'game';
  PERFORM pg_temp.expect('both answers', jsonb_array_length(v_game -> 'answers')::text, '2');
  -- The time runs out: nothing for that question, and it waits again.
  PERFORM pg_temp.go('b', v_id);
  UPDATE public.more_less_players SET turn_ends_at = now() - interval '1 hour' WHERE game_id = v_id::uuid AND seat = 2;
  v_game := pg_temp.get('b', v_id);
  PERFORM pg_temp.expect('late', concat_ws(' ', v_game -> 'current' ->> 'turn', v_game -> 'current' ->> 'is_paused'), '3 true');
  FOR v_turn IN 3..10 LOOP
    PERFORM pg_temp.go('b', v_id);
    PERFORM pg_temp.say('b', v_id, v_turn, true);
  END LOOP;
  PERFORM pg_temp.invited('c', v_id, false);
  PERFORM pg_temp.expect('declined, no news left', pg_temp.events('c', v_id), NULL);
  PERFORM pg_temp.expect('still open', pg_temp.get('a', v_id) ->> 'status', 'playing');
  UPDATE public.more_less_games SET expires_at = now() WHERE id = v_id::uuid;
  PERFORM public.close_more_less_games();
  v_game := pg_temp.get('b', v_id);
  PERFORM pg_temp.expect('over', concat_ws(' ', v_game ->> 'status', v_game ->> 'result', v_game ->> 'xp'), 'finished won 5');
  PERFORM pg_temp.expect('news of the first', split_part(pg_temp.events('a', v_id), '+', 1), 'lost');
  PERFORM pg_temp.expect('news of the winner', pg_temp.events('b', v_id), 'invited won+5');
  PERFORM pg_temp.expect('who missed it', pg_temp.get('d', v_id) ->> 'my_status', 'missed');
  PERFORM pg_temp.expect('too late', pg_temp.invited('d', v_id, true) ->> 'reason', 'closed');

  -- Nobody answers.
  v_id := pg_temp.start('a', 'd') -> 'game' ->> 'id';
  UPDATE public.more_less_games SET expires_at = now() WHERE id = v_id::uuid;
  PERFORM public.close_more_less_games();
  PERFORM pg_temp.expect('alone', (pg_temp.get('a', v_id) ->> 'status') || ' ' || pg_temp.events('a', v_id), 'expired expired');
END $$;

-- Friends who are here play together.
DO $$
DECLARE
  v_id text;
  v_game jsonb;
BEGIN
  PERFORM pg_temp.act('b', 'public.report_presence()');
  v_game := pg_temp.start('a', 'bd') -> 'game';
  v_id := v_game ->> 'id';
  PERFORM pg_temp.expect('lobby', v_game ->> 'status', 'lobby');
  PERFORM pg_temp.expect('invitations', pg_temp.events('b', v_id) || ' ' || pg_temp.events('d', v_id), 'invited_live invited');
  -- Everybody who is here has come, so it starts.
  v_game := pg_temp.invited('b', v_id, true) -> 'game';
  PERFORM pg_temp.expect('live', concat_ws(' ', v_game ->> 'status', v_game ->> 'is_live', v_game -> 'current' ->> 'is_paused'), 'playing true false');
  v_game := pg_temp.say('a', v_id, 1, true) -> 'game';
  PERFORM pg_temp.expect('waits for the other', v_game -> 'current' ->> 'turn', '1');
  PERFORM pg_temp.expect('that he answered, not what',
    (SELECT string_agg(e ->> 'has_answered', ' ' ORDER BY e ->> 'seat') FROM jsonb_array_elements(pg_temp.get('b', v_id) -> 'players') e) ||
    (pg_temp.get('b', v_id) -> 'answers')::text, 'true false false[]');
  v_game := pg_temp.say('b', v_id, 1, false) -> 'game';
  PERFORM pg_temp.expect('next', v_game -> 'current' ->> 'turn', '2');
  -- Whoever is silent twice is not waited for.
  FOR i IN 2..3 LOOP
    PERFORM pg_temp.say('a', v_id, i, true);
    UPDATE public.more_less_players SET turn_ends_at = clock_timestamp() - interval '2 seconds' WHERE game_id = v_id::uuid AND is_live;
    PERFORM pg_temp.get('a', v_id);
  END LOOP;
  PERFORM pg_temp.expect('alone at last', pg_temp.say('a', v_id, 4, true) -> 'game' -> 'current' ->> 'turn', '5');
  -- Everybody leaves: it stays as it is, and the third can still play.
  UPDATE public.more_less_players SET turn_ends_at = now() - interval '5 minutes' WHERE game_id = v_id::uuid AND is_live;
  PERFORM public.close_more_less_games();
  v_game := pg_temp.get('a', v_id);
  PERFORM pg_temp.expect('left', concat_ws(' ', v_game ->> 'my_status', v_game ->> 'status'), 'done playing');
  PERFORM pg_temp.invited('d', v_id, false);
  PERFORM pg_temp.expect('over', pg_temp.get('a', v_id) ->> 'result', 'won');

  -- Two of them, a draw: it goes on until somebody is better.
  PERFORM pg_temp.act('b', 'public.report_presence()');
  v_id := pg_temp.start('a', 'b') -> 'game' ->> 'id';
  PERFORM pg_temp.invited('b', v_id, true);
  FOR i IN 1..11 LOOP
    PERFORM pg_temp.say('a', v_id, i, true);
    v_game := pg_temp.say('b', v_id, i, true) -> 'game';
  END LOOP;
  PERFORM pg_temp.expect('extra time', concat_ws(' ', v_game ->> 'status', v_game -> 'current' ->> 'turn'), 'playing 12');
  PERFORM pg_temp.say('a', v_id, 12, true);
  v_game := pg_temp.say('b', v_id, 12, false) -> 'game';
  PERFORM pg_temp.expect('decided', concat_ws(' ', v_game ->> 'status', v_game ->> 'result'), 'finished lost');
  PERFORM pg_temp.expect('both saw it', pg_temp.events('a', v_id), NULL);

  -- Called off, or the creator is gone.
  PERFORM pg_temp.act('b', 'public.report_presence()');
  v_id := pg_temp.start('a', 'b') -> 'game' ->> 'id';
  PERFORM pg_temp.invited('a', v_id, false);
  PERFORM pg_temp.expect('called off', (pg_temp.get('a', v_id) ->> 'status') || coalesce(pg_temp.events('b', v_id), ''), 'cancelled');
  v_id := pg_temp.start('a', 'b') -> 'game' ->> 'id';
  UPDATE public.more_less_games SET lobby_ends_at = now() - interval '1 second' WHERE id = v_id::uuid;
  UPDATE public.player_presence SET seen_at = now() - interval '1 minute' WHERE user_id = pg_temp.uid('a');
  PERFORM public.close_more_less_games();
  PERFORM pg_temp.expect('gone', (SELECT status FROM public.more_less_games WHERE id = v_id::uuid), 'cancelled');

  -- A block ends what the two would play.
  v_id := pg_temp.start('a', 'c') -> 'game' ->> 'id';
  INSERT INTO public.blocks (blocker_id, blocked_id) VALUES (pg_temp.uid('c'), pg_temp.uid('a'));
  PERFORM pg_temp.expect('blocked', (SELECT count(*) FROM public.more_less_games WHERE id = v_id::uuid)::text, '0');
  -- So does a deleted account.
  v_id := pg_temp.start('a', 'd') -> 'game' ->> 'id';
  DELETE FROM public.profiles WHERE id = pg_temp.uid('d');
  PERFORM pg_temp.expect('deleted', (SELECT count(*) FROM public.more_less_games WHERE id = v_id::uuid)::text, '0');
END $$;

ROLLBACK;
\echo 'more or less checks: PASS'
