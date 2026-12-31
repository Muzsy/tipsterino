\echo 'card battle checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('dc000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'cards_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c', 'd']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('dc000000-0000-0000-0000-00000000000' || p_key)::uuid;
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
CREATE FUNCTION pg_temp.start(p_key text, p_friend text DEFAULT NULL, p_league integer DEFAULT NULL, p_rematch text DEFAULT NULL,
                              p_request uuid DEFAULT gen_random_uuid()) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.start_card_battle(%L, %L, %L, %L)', p_request, pg_temp.uid(p_friend), p_league, p_rematch));
$$;
CREATE FUNCTION pg_temp.answer(p_key text, p_id text, p_accept boolean) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.answer_card_battle(%L, %L)', p_id, p_accept));
$$;
CREATE FUNCTION pg_temp.get(p_key text, p_id text) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.get_card_battle(%L)', p_id));
$$;
CREATE FUNCTION pg_temp.lay(p_key text, p_id text, p_round integer, p_number integer, p_topic text DEFAULT NULL) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.play_battle_card(%L, %s, %s, %L)', p_id, p_round, p_number, p_topic)) -> 'battle';
$$;
CREATE FUNCTION pg_temp.events(p_key text, p_id text) RETURNS text LANGUAGE sql AS $$
  SELECT string_agg(code || coalesce('+' || amount, ''), ' ' ORDER BY created_at, code) FROM public.user_events
   WHERE user_id = pg_temp.uid(p_key) AND type = 'card_battle' AND payload ->> 'battle_id' = p_id;
$$;
-- Deals it again: side 1 is stronger in goals, side 2 in the table, and form is always equal.
CREATE FUNCTION pg_temp.fix(p_id text) RETURNS void LANGUAGE sql AS $$
  UPDATE public.card_battle_cards SET goals = CASE side WHEN 1 THEN 50 ELSE 10 END + number, form = 7,
         place = CASE side WHEN 1 THEN 10 ELSE 0 END + number WHERE battle_id = p_id::uuid;
$$;

INSERT INTO public.friends (user_id, friend_id, status)
SELECT pg_temp.uid('a'), pg_temp.uid(f), 'pending' FROM unnest(ARRAY['b', 'c', 'd']) f;
UPDATE public.friends SET status = 'accepted' WHERE user_id = pg_temp.uid('a');

UPDATE public.leagues SET is_enabled = false;
INSERT INTO public.leagues (id, name) VALUES (990001, 'Check League'), (990002, 'New League'), (990003, 'Two Tables');
CREATE FUNCTION pg_temp.standings(p_played integer, p_groups integer DEFAULT 1) RETURNS jsonb LANGUAGE sql AS $$
  SELECT jsonb_agg(jsonb_build_object('club_id', 990000 + n, 'club', 'Club ' || n, 'played', p_played, 'won', 13 - n,
           'goals_for', 40 - 2 * n, 'rank', (n - 1) / p_groups + 1, 'form', (ARRAY['WWWWW', 'WDLWD', 'LLLDL'])[n % 3 + 1]))
    FROM generate_series(1, 12) n;
$$;

DO $$
DECLARE
  v_name text;
  v_request uuid := gen_random_uuid();
  v_game jsonb;
  v_id text;
  v_round integer;
  v_topic text;
  v_card jsonb;
BEGIN
  FOREACH v_name IN ARRAY ARRAY['get_card_battles()', 'get_card_battle(uuid)', 'get_card_battle_options()',
    'start_card_battle(uuid, uuid, integer, uuid)', 'answer_card_battle(uuid, boolean)',
    'play_battle_card(uuid, integer, integer, text)'] LOOP
    IF has_function_privilege('anon', 'public.' || v_name, 'EXECUTE')
       OR NOT has_function_privilege('authenticated', 'public.' || v_name, 'EXECUTE') THEN
      RAISE EXCEPTION 'wrong privileges on %', v_name;
    END IF;
  END LOOP;
  FOR v_name IN SELECT p.oid::regprocedure::text FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace
     AND p.proname ~ 'card_battle|battle_card' AND p.proname NOT IN ('get_card_battles', 'get_card_battle',
       'get_card_battle_options', 'start_card_battle', 'answer_card_battle', 'play_battle_card') LOOP
    IF has_function_privilege('authenticated', v_name, 'EXECUTE') THEN
      RAISE EXCEPTION 'too many privileges on %', v_name;
    END IF;
  END LOOP;
  FOREACH v_name IN ARRAY ARRAY['card_battles', 'card_battle_cards', 'card_battle_rounds'] LOOP
    IF has_table_privilege('authenticated', 'public.' || v_name, 'SELECT') THEN
      RAISE EXCEPTION 'too many privileges on %', v_name;
    END IF;
  END LOOP;

  PERFORM pg_temp.expect('starts switched off', public.app_setting('card_battle_enabled')::text, '0');
  PERFORM pg_temp.expect('off', pg_temp.start('a') ->> 'reason', 'not_found');
  UPDATE public.app_settings SET value = 1 WHERE key IN ('card_battle_enabled', 'shop_enabled', 'match_data_enabled');
  UPDATE public.app_settings SET value = 0 WHERE key = 'more_less_enabled';
  PERFORM pg_temp.expect('no tables', pg_temp.start('a') ->> 'reason', 'no_data');

  INSERT INTO public.league_tables (league_id, season, standings, synced_at)
  VALUES (990001, 2026, pg_temp.standings(20), now()), (990002, 2026, pg_temp.standings(2), now()),
         (990003, 2026, pg_temp.standings(20, 2), now());
  PERFORM pg_temp.expect('one table with enough matches', (pg_temp.act('a', 'public.get_card_battle_options()') -> 'leagues')::text,
                         '[{"id": 990001, "name": "Check League"}]');
  PERFORM pg_temp.expect('the season before is needed too', (SELECT count(*) FROM public.leagues_due_for_previous_table())::text, '3');

  -- Against the machine.
  v_game := pg_temp.start('a', NULL, NULL, NULL, v_request) -> 'battle';
  v_id := v_game ->> 'id';
  PERFORM pg_temp.expect('repeated', pg_temp.start('a', NULL, NULL, NULL, v_request) -> 'battle' ->> 'id', v_id);
  PERFORM pg_temp.expect('two left', pg_temp.act('a', 'public.get_card_battle_options()') ->> 'machine_left', '2');
  PERFORM pg_temp.expect('five cards', jsonb_array_length(v_game -> 'cards')::text, '5');
  PERFORM pg_temp.expect('ten clubs', (SELECT count(DISTINCT club_id)::text FROM public.card_battle_cards WHERE battle_id = v_id::uuid), '10');
  PERFORM pg_temp.expect('one of every pair', (SELECT count(*)::text FROM public.card_battle_cards a
    JOIN public.card_battle_cards b USING (battle_id, number) WHERE battle_id = v_id::uuid AND a.side = 1 AND b.side = 2
     AND abs(a.place - b.place) <= 3), '5');
  PERFORM pg_temp.expect('form', (SELECT string_agg(DISTINCT results || ' ' || form, ', ' ORDER BY results || ' ' || form)
    FROM public.card_battle_clubs(990001, false)), 'LLLDL 1, WDLWD 8, WWWWW 15');
  PERFORM pg_temp.expect('nobody else sees it', pg_temp.get('b', v_id)::text, NULL);
  PERFORM pg_temp.expect('my turn', v_game ->> 'turn', '{"round": 1, "value": 1, "is_mine": true, "ms_left": null}');
  WHILE v_game ->> 'status' = 'playing' LOOP
    v_round := (v_game -> 'turn' ->> 'round')::integer;
    PERFORM pg_temp.expect('always my turn', v_game -> 'turn' ->> 'is_mine', 'true');
    SELECT c INTO v_card FROM jsonb_array_elements(v_game -> 'cards') c WHERE c ->> 'round' IS NULL LIMIT 1;
    v_topic := NULL;
    IF v_round % 2 = 1 THEN
      v_topic := CASE v_round WHEN 1 THEN 'goals' ELSE 'form' END;
      IF v_round = 3 THEN
        PERFORM pg_temp.expect('the same topic again',
          (pg_temp.lay('a', v_id, 3, (v_card ->> 'number')::integer, 'goals') -> 'turn')::text, (v_game -> 'turn')::text);
      END IF;
    ELSE
      PERFORM pg_temp.expect('the machine has said a topic, its card is a secret',
        (SELECT concat_ws(' ', r ->> 'is_mine', r ->> 'is_over', coalesce(r ->> 'other_card', 'secret'))
           FROM jsonb_array_elements(v_game -> 'rounds') r WHERE r ->> 'round' = v_round::text), 'false false secret');
    END IF;
    v_game := pg_temp.lay('a', v_id, v_round, (v_card ->> 'number')::integer, v_topic);
    PERFORM pg_temp.expect('a repeated card', (pg_temp.lay('a', v_id, v_round, (v_card ->> 'number')::integer, v_topic) - 'expires_at')::text,
                           (v_game - 'expires_at')::text);
  END LOOP;
  PERFORM pg_temp.expect('always a winner', (v_game ->> 'status') || ' ' || (v_game ->> 'result' IN ('won', 'lost')), 'finished true');
  PERFORM pg_temp.expect('no news about the machine', pg_temp.events('a', v_id), NULL);
  PERFORM pg_temp.expect('TippDuck', pg_temp.act('a', format('public.get_shop_reward(''card_battle'', %L)', v_id))::text, '1');
  UPDATE public.app_settings SET value = 1 WHERE key = 'shop_penalties_per_week';
  PERFORM pg_temp.expect('one limit', public.shop_limit_reached(pg_temp.uid('a'), 'more_less', now())::text, 'true');

  -- The other one begins the rematch, so the machine has laid a card already.
  v_game := pg_temp.start('a', NULL, 990001, v_id) -> 'battle';
  PERFORM pg_temp.expect('rematch', concat_ws(' ', v_game -> 'rounds' -> 0 ->> 'is_mine', v_game -> 'turn' ->> 'is_mine'), 'false true');
  PERFORM pg_temp.start('a');
  PERFORM pg_temp.expect('three a day', pg_temp.start('a') ->> 'reason', 'too_many_games');

  -- Early in the season the cards have the numbers of the one before.
  INSERT INTO public.previous_league_tables (league_id, season, standings, synced_at)
  VALUES (990002, 2025, pg_temp.standings(33), now());
  v_game := pg_temp.start('b', NULL, 990002) -> 'battle';
  PERFORM pg_temp.expect('the season before', concat_ws(' ', v_game ->> 'league', v_game ->> 'is_previous',
    v_game -> 'cards' -> 0 ->> 'results'), 'New League true');
  PERFORM pg_temp.expect('wins for form', (SELECT bool_and(form = 13 - (club_id - 990000))::text
    FROM public.card_battle_cards WHERE battle_id = (v_game ->> 'id')::uuid), 'true');
END $$;

-- Many battles of the machine: every one ends, with three points.
DO $$
DECLARE
  v_id uuid;
  v_battle public.card_battles;
  v_number integer;
  v_topic text;
BEGIN
  FOR i IN 1..60 LOOP
    INSERT INTO public.card_battles (mode, created_by, request_id, status, league_id, league_name, is_previous, first_side, final_topic, turn_ends_at)
    VALUES ('machine', pg_temp.uid('d'), gen_random_uuid(), 'invited', 990001, 'Check League', false, 1 + i % 2,
            (ARRAY['goals', 'form', 'place'])[1 + i % 3], now() + interval '1 hour') RETURNING id INTO v_id;
    PERFORM public.deal_card_battle(v_id);
    PERFORM public.begin_card_battle(v_id, false);
    LOOP
      SELECT * INTO v_battle FROM public.card_battles WHERE id = v_id;
      EXIT WHEN v_battle.status <> 'playing';
      SELECT number INTO v_number FROM public.card_battle_cards WHERE battle_id = v_id AND side = 1 AND round IS NULL ORDER BY random() LIMIT 1;
      v_topic := NULL;
      IF public.card_battle_caller(v_battle) = 1 THEN
        SELECT t INTO v_topic FROM unnest(ARRAY['goals', 'form', 'place']) t
         WHERE t NOT IN (SELECT topic FROM public.card_battle_rounds WHERE battle_id = v_id AND caller = 1) ORDER BY random() LIMIT 1;
      END IF;
      PERFORM public.lay_battle_card(v_id, 1, v_number, v_topic);
      PERFORM public.play_card_battle_machine(v_id);
    END LOOP;
    PERFORM pg_temp.expect('ends with three points', greatest(v_battle.points_1, v_battle.points_2)::text, '3');
  END LOOP;
  PERFORM pg_temp.expect('at most five rounds', (SELECT (max(round) = 5)::text FROM public.card_battle_rounds), 'true');
END $$;

-- A friend who is not here: a day for each step.
DO $$
DECLARE
  v_id text;
  v_game jsonb;
BEGIN
  UPDATE public.app_settings SET value = 1 WHERE key = 'push_enabled';
  INSERT INTO public.push_subscriptions (endpoint, user_id, p256dh, auth, locale)
  VALUES ('https://push.example/cards', pg_temp.uid('b'), repeat('p', 87), repeat('a', 22), 'hu');
  PERFORM pg_temp.expect('not a friend', pg_temp.start('b', 'c') ->> 'reason', 'not_friends');
  v_game := pg_temp.start('a', 'b') -> 'battle';
  v_id := v_game ->> 'id';
  PERFORM pg_temp.fix(v_id);
  UPDATE public.card_battles SET final_topic = 'form' WHERE id = v_id::uuid;
  PERFORM pg_temp.expect('starts alone', concat_ws(' ', v_game ->> 'status', v_game ->> 'is_live', v_game -> 'turn' ->> 'is_mine'), 'playing false true');
  PERFORM pg_temp.expect('no news before the first card', pg_temp.events('b', v_id), NULL);
  PERFORM pg_temp.expect('not in the list either', (pg_temp.act('b', 'public.get_card_battles()') @> jsonb_build_array(jsonb_build_object('id', v_id)))::text, 'false');
  PERFORM pg_temp.lay('a', v_id, 1, 1, 'goals');
  PERFORM pg_temp.expect('invited', pg_temp.events('b', v_id), 'invited');
  PERFORM pg_temp.expect('push', (SELECT concat_ws(' ', p ->> 'kind', p ->> 'code', p ->> 'nickname', p ->> 'id' = v_id)
                                    FROM public.claim_pushes() p WHERE p ->> 'kind' = 'card_battle'), 'card_battle invited cards_a t');
  PERFORM pg_temp.expect('one at a time', pg_temp.start('b', 'a') ->> 'reason', 'already_open');
  v_game := pg_temp.get('b', v_id);
  PERFORM pg_temp.expect('nothing before accepting', concat(v_game -> 'cards', v_game -> 'rounds'), '[][]');
  PERFORM pg_temp.lay('b', v_id, 1, 1);
  PERFORM pg_temp.expect('no card either', (SELECT round::text FROM public.card_battles WHERE id = v_id::uuid), '1');

  v_game := pg_temp.answer('b', v_id, true) -> 'battle';
  PERFORM pg_temp.expect('accepted', concat_ws(' ', jsonb_array_length(v_game -> 'cards'), v_game -> 'rounds' -> 0 ->> 'topic',
    coalesce(v_game -> 'rounds' -> 0 ->> 'other_card', 'secret')), '5 goals secret');
  -- One visit has two steps.
  v_game := pg_temp.lay('b', v_id, 1, 1);
  PERFORM pg_temp.expect('counted', concat_ws(' ', v_game -> 'rounds' -> 0 ->> 'winner', v_game -> 'rounds' -> 0 -> 'other_card' ->> 'goals',
    v_game -> 'turn' ->> 'round', v_game -> 'turn' ->> 'is_mine'), 'other 51 2 true');
  PERFORM pg_temp.expect('no news yet', pg_temp.events('a', v_id), NULL);
  PERFORM pg_temp.lay('b', v_id, 2, 2, 'place');
  PERFORM pg_temp.expect('news', concat_ws(' ', pg_temp.events('a', v_id), pg_temp.events('b', v_id)), 'your_turn');
  PERFORM pg_temp.lay('a', v_id, 2, 2);
  -- A draw: the next round is worth more.
  PERFORM pg_temp.lay('a', v_id, 3, 3, 'form');
  v_game := pg_temp.lay('b', v_id, 3, 3);
  PERFORM pg_temp.expect('a draw', concat_ws(' ', coalesce(v_game -> 'rounds' -> 2 ->> 'winner', 'nobody'), v_game -> 'turn' ->> 'value'), 'nobody 2');
  PERFORM pg_temp.lay('b', v_id, 4, 4, 'goals');
  -- It gives the third point to the first one, so there is no fifth round.
  v_game := pg_temp.lay('a', v_id, 4, 4);
  PERFORM pg_temp.expect('over', concat_ws(' ', v_game ->> 'status', v_game ->> 'result', jsonb_array_length(v_game -> 'rounds')), 'finished won 4');
  PERFORM pg_temp.expect('news of the end', concat_ws(' ', pg_temp.events('a', v_id), pg_temp.events('b', v_id)), 'lost');

  -- The last round goes by itself, and the table decides a draw there.
  v_id := pg_temp.start('a', 'b') -> 'battle' ->> 'id';
  PERFORM pg_temp.fix(v_id);
  UPDATE public.card_battles SET final_topic = 'form' WHERE id = v_id::uuid;
  PERFORM pg_temp.lay('a', v_id, 1, 1, 'goals');
  PERFORM pg_temp.answer('b', v_id, true);
  PERFORM pg_temp.lay('b', v_id, 1, 1);
  PERFORM pg_temp.lay('b', v_id, 2, 2, 'place');
  PERFORM pg_temp.lay('a', v_id, 2, 2);
  PERFORM pg_temp.lay('a', v_id, 3, 3, 'place');
  PERFORM pg_temp.lay('b', v_id, 3, 3);
  PERFORM pg_temp.lay('b', v_id, 4, 4, 'goals');
  v_game := pg_temp.lay('a', v_id, 4, 4);
  PERFORM pg_temp.expect('the fifth', concat_ws(' ', v_game ->> 'result', v_game -> 'rounds' -> 4 ->> 'topic',
    v_game -> 'rounds' -> 4 ->> 'winner', v_game -> 'rounds' -> 4 -> 'other_card' ->> 'number'), 'lost form other 5');

  -- Whoever does not step in time has lost, but not before accepting.
  v_id := pg_temp.start('a', 'b', NULL, v_id) -> 'battle' ->> 'id';
  PERFORM pg_temp.expect('the other one begins', pg_temp.events('b', v_id), 'invited');
  UPDATE public.card_battles SET turn_ends_at = now() - interval '1 second' WHERE id = v_id::uuid;
  PERFORM public.close_card_battles();
  PERFORM pg_temp.expect('never came', concat_ws(' ', pg_temp.get('a', v_id) ->> 'status', pg_temp.events('a', v_id), pg_temp.events('b', v_id)), 'expired expired');
  v_id := pg_temp.start('a', 'c') -> 'battle' ->> 'id';
  PERFORM pg_temp.lay('a', v_id, 1, 1, 'goals');
  PERFORM pg_temp.answer('c', v_id, true);
  UPDATE public.card_battles SET turn_ends_at = now() - interval '1 second' WHERE id = v_id::uuid;
  PERFORM public.close_card_battles();
  v_game := pg_temp.get('a', v_id);
  PERFORM pg_temp.expect('out of time', concat_ws(' ', v_game ->> 'result', v_game ->> 'is_timed_out',
    split_part(pg_temp.events('a', v_id), '+', 1), pg_temp.events('c', v_id)), 'won true won lost');
  PERFORM pg_temp.act('c', 'public.get_shop()');
  PERFORM pg_temp.expect('no TippDuck for leaving', (SELECT count(*)::text FROM public.shop_ledger WHERE user_id = pg_temp.uid('c')), '0');

  -- Declined; and what nobody has begun is not in the way.
  v_id := pg_temp.start('a', 'c') -> 'battle' ->> 'id';
  v_id := pg_temp.start('a', 'c') -> 'battle' ->> 'id';
  PERFORM pg_temp.lay('a', v_id, 1, 1, 'goals');
  PERFORM pg_temp.answer('c', v_id, false);
  PERFORM pg_temp.expect('declined', concat_ws(' ', pg_temp.get('a', v_id) ->> 'status', pg_temp.events('a', v_id), pg_temp.events('c', v_id)), 'declined declined');
  PERFORM pg_temp.expect('too late', pg_temp.answer('c', v_id, true) ->> 'reason', 'closed');
END $$;

-- Friends who are here play together.
DO $$
DECLARE
  v_id text;
  v_game jsonb;
BEGIN
  PERFORM pg_temp.act('b', 'public.report_presence()');
  v_id := pg_temp.start('a', 'b') -> 'battle' ->> 'id';
  PERFORM pg_temp.fix(v_id);
  PERFORM pg_temp.expect('waits', concat_ws(' ', pg_temp.get('a', v_id) ->> 'status', pg_temp.events('b', v_id)), 'invited invited_live');
  v_game := pg_temp.answer('b', v_id, true) -> 'battle';
  PERFORM pg_temp.expect('live', concat_ws(' ', v_game ->> 'status', v_game ->> 'is_live', v_game -> 'turn' ->> 'is_mine',
    (v_game -> 'turn' ->> 'ms_left')::integer > 14000), 'playing true false t');
  PERFORM pg_temp.lay('a', v_id, 1, 1, 'goals');
  -- The time runs out: any card is laid for them, and the next step is theirs as well.
  UPDATE public.card_battles SET turn_ends_at = clock_timestamp() - interval '2 seconds' WHERE id = v_id::uuid;
  v_game := pg_temp.get('a', v_id);
  PERFORM pg_temp.expect('laid for them', concat_ws(' ', v_game -> 'rounds' -> 0 ->> 'winner', v_game -> 'turn' ->> 'round'), 'me 2');
  UPDATE public.card_battles SET turn_ends_at = clock_timestamp() - interval '2 seconds' WHERE id = v_id::uuid;
  v_game := pg_temp.get('a', v_id);
  PERFORM pg_temp.expect('a topic too', concat_ws(' ', jsonb_array_length(v_game -> 'rounds'), v_game -> 'turn' ->> 'is_mine'), '2 true');
  PERFORM pg_temp.expect('no news while live', pg_temp.events('a', v_id), NULL);
  -- Everybody leaves: it goes on later.
  UPDATE public.card_battles SET turn_ends_at = clock_timestamp() - interval '5 minutes' WHERE id = v_id::uuid;
  PERFORM public.close_card_battles();
  PERFORM pg_temp.expect('later', concat_ws(' ', pg_temp.get('a', v_id) ->> 'is_live', pg_temp.events('a', v_id)), 'false your_turn');
  DELETE FROM public.card_battles WHERE id = v_id::uuid;
  PERFORM pg_temp.expect('nothing is left', pg_temp.events('a', v_id), NULL);

  -- Called off; begun without waiting; the creator is gone.
  PERFORM pg_temp.act('b', 'public.report_presence()');
  v_id := pg_temp.start('a', 'b') -> 'battle' ->> 'id';
  PERFORM pg_temp.answer('a', v_id, false);
  PERFORM pg_temp.expect('called off', concat_ws(' ', pg_temp.get('a', v_id) ->> 'status', pg_temp.events('b', v_id)), 'cancelled');
  v_id := pg_temp.start('a', 'b') -> 'battle' ->> 'id';
  v_game := pg_temp.answer('a', v_id, true) -> 'battle';
  PERFORM pg_temp.expect('without them', concat_ws(' ', v_game ->> 'status', v_game ->> 'is_live', pg_temp.events('b', v_id)), 'playing false');
  v_id := pg_temp.start('a', 'b') -> 'battle' ->> 'id';
  UPDATE public.card_battles SET turn_ends_at = now() - interval '1 second' WHERE id = v_id::uuid;
  UPDATE public.player_presence SET seen_at = now() - interval '1 minute' WHERE user_id = pg_temp.uid('a');
  PERFORM public.close_card_battles();
  PERFORM pg_temp.expect('gone', (SELECT status FROM public.card_battles WHERE id = v_id::uuid), 'cancelled');

  -- A block ends what the two would play, and so does a deleted account.
  v_id := pg_temp.start('a', 'c') -> 'battle' ->> 'id';
  INSERT INTO public.blocks (blocker_id, blocked_id) VALUES (pg_temp.uid('c'), pg_temp.uid('a'));
  PERFORM pg_temp.expect('blocked', (SELECT count(*)::text FROM public.card_battles WHERE id = v_id::uuid), '0');
  v_id := pg_temp.start('a', 'd') -> 'battle' ->> 'id';
  DELETE FROM public.profiles WHERE id = pg_temp.uid('d');
  PERFORM pg_temp.expect('deleted', (SELECT count(*)::text FROM public.card_battles WHERE id = v_id::uuid), '0');
END $$;

ROLLBACK;
\echo 'card battle checks: PASS'
