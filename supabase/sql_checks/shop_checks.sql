\echo 'shop checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('d9000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'shop_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c', 'd']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('d9000000-0000-0000-0000-00000000000' || p_key)::uuid;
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
  PERFORM set_config('request.jwt.claim.sub', '', true);
  RETURN v_answer;
END $$;
CREATE FUNCTION pg_temp.balance(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, 'public.get_shop()') ->> 'balance';
$$;

UPDATE public.app_settings SET value = 1 WHERE key IN ('machine_enabled');
INSERT INTO public.leagues (id, name) VALUES (-1, 'Shop test league');
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
VALUES (-1, -1, 2030, now() - interval '3 hours', 'FT', 'Home', 'Away');

-- A finished challenge. p_winner is the side; p_result can be void.
CREATE FUNCTION pg_temp.challenge(p_1 text, p_2 text, p_winner integer, p_ago interval DEFAULT '1 minute',
                                  p_result text DEFAULT 'home') RETURNS uuid LANGUAGE plpgsql AS $$
DECLARE v_id uuid;
BEGIN
  INSERT INTO public.challenges (created_by, request_id, status, winner_side, postponed_wait_hours, closed_at)
  VALUES (pg_temp.uid(p_1), gen_random_uuid(), 'finished', p_winner, 48, now() - p_ago) RETURNING id INTO v_id;
  INSERT INTO public.challenge_participants (challenge_id, user_id, side, joined_at)
  VALUES (v_id, pg_temp.uid(p_1), 1, now()), (v_id, pg_temp.uid(p_2), 2, now());
  INSERT INTO public.challenge_fixtures (challenge_id, fixture_id, home, draw, away, original_kickoff_at, result)
  VALUES (v_id, -1, 2, 3, 4, now() - interval '3 hours', p_result);
  RETURN v_id;
END $$;
CREATE FUNCTION pg_temp.machine(p_key text, p_result text) RETURNS uuid LANGUAGE plpgsql AS $$
DECLARE v_id uuid;
BEGIN
  INSERT INTO public.machine_rounds (user_id, request_id, postponed_wait_hours, finished_at)
  VALUES (pg_temp.uid(p_key), gen_random_uuid(), 48, now()) RETURNING id INTO v_id;
  INSERT INTO public.machine_entries (round_id, user_id, submitted_at, result)
  VALUES (v_id, pg_temp.uid(p_key), now(), p_result);
  INSERT INTO public.machine_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at, result)
  VALUES (v_id, -1, 2, 3, 4, now() - interval '3 hours', 'home');
  RETURN v_id;
END $$;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_role text;
  v_object text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    FOREACH v_object IN ARRAY ARRAY['shop_ledger', 'shop_items', 'user_items', 'shop_looks', 'challenge_phrases'] LOOP
      IF has_table_privilege(v_role, 'public.' || v_object, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE') THEN
        RAISE EXCEPTION '% can access %', v_role, v_object;
      END IF;
    END LOOP;
    FOREACH v_object IN ARRAY ARRAY[
      'post_shop_points(uuid, text, integer, text, timestamptz)', 'award_shop_points(uuid)',
      'admin_adjust_shop_points(uuid, integer, text)', 'shop_balance(uuid)', 'lock_shop_points(uuid)',
      'shop_limit_reached(uuid, text, timestamptz, uuid)', 'challenge_style(public.challenges, uuid)'
    ] LOOP
      IF has_function_privilege(v_role, 'public.' || v_object, 'EXECUTE') THEN
        RAISE EXCEPTION '% can call %', v_role, v_object;
      END IF;
    END LOOP;
  END LOOP;
  FOREACH v_object IN ARRAY ARRAY[
    'get_shop()', 'get_shop_reward(text, uuid)', 'buy_shop_item(text, integer)', 'use_shop_item(text, text)',
    'send_challenge_phrase(uuid, text)'
  ] LOOP
    IF has_function_privilege('anon', 'public.' || v_object, 'EXECUTE') THEN
      RAISE EXCEPTION 'anon can call %', v_object;
    END IF;
  END LOOP;
  IF NOT EXISTS (SELECT 1 FROM cron.job WHERE active AND jobname = 'award-shop-points') THEN
    RAISE EXCEPTION 'the scheduled job is missing';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Points
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_id uuid;
  v_week_start timestamptz;
BEGIN
  -- Off: nothing is given or shown.
  PERFORM pg_temp.expect('starts switched off', public.app_setting('shop_enabled')::text, '0');
  v_id := pg_temp.challenge('a', 'b', 1);
  PERFORM pg_temp.expect('off', public.award_shop_points()::text, '0');
  PERFORM pg_temp.expect('off, shop', pg_temp.act('a', 'public.get_shop()')::text, NULL);
  PERFORM pg_temp.expect('off, buying', pg_temp.act('a', 'public.buy_shop_item(''card_night'', 10)') ->> 'reason', 'not_found');
  PERFORM pg_temp.expect('off, style', pg_temp.act('a', format('public.get_challenge(%L)', v_id)) ->> 'style', NULL);
  DELETE FROM public.challenges;

  -- For the testers only.
  UPDATE public.app_settings SET value = 2 WHERE key = 'shop_enabled';
  INSERT INTO public.testers (user_id) VALUES (pg_temp.uid('a'));
  PERFORM pg_temp.challenge('a', 'b', 2);
  PERFORM pg_temp.expect('one tester', public.award_shop_points()::text, '1');
  PERFORM pg_temp.expect('the tester lost', public.shop_balance(pg_temp.uid('a'))::text, '1');
  PERFORM pg_temp.expect('no tester', pg_temp.act('b', 'public.get_shop()')::text, NULL);
  UPDATE public.app_settings SET value = 1 WHERE key = 'shop_enabled';

  -- One for playing, one more for winning, once for each game.
  PERFORM pg_temp.expect('winner', pg_temp.balance('b'), '2');
  PERFORM pg_temp.expect('again', public.award_shop_points()::text, '0');
  v_id := pg_temp.challenge('a', 'b', NULL);
  PERFORM pg_temp.expect('draw', pg_temp.act('a', format('public.get_shop_reward(''challenge'', %L)', v_id))::text, '1');

  -- The third with the same friend in a week, a void one and an old one bring nothing.
  v_id := pg_temp.challenge('a', 'b', 1);
  PERFORM pg_temp.expect('same friend', pg_temp.act('a', format('public.get_shop_reward(''challenge'', %L)', v_id))::text, '0');
  v_id := pg_temp.challenge('a', 'c', 1, p_result => 'void');
  PERFORM pg_temp.expect('void', pg_temp.act('a', format('public.get_shop_reward(''challenge'', %L)', v_id))::text, '0');
  v_id := pg_temp.challenge('a', 'c', 1, '3 days');
  PERFORM pg_temp.expect('old', pg_temp.act('a', format('public.get_shop_reward(''challenge'', %L)', v_id))::text, '0');
  -- Another friend, then the week is full.
  PERFORM pg_temp.challenge('a', 'c', 1);
  PERFORM pg_temp.expect('another friend', pg_temp.balance('a'), '4');
  PERFORM pg_temp.challenge('a', 'd', 1);
  PERFORM pg_temp.expect('week is full', pg_temp.balance('a'), '4');
  PERFORM pg_temp.expect('the other gets it', pg_temp.balance('d'), '1');
  -- The limit is that of the week in which the game ended.
  SELECT starts_at INTO v_week_start FROM public.period_bounds('week', now());
  PERFORM pg_temp.expect('last week is not full',
    public.shop_limit_reached(pg_temp.uid('a'), 'challenge', v_week_start - interval '1 second', pg_temp.uid('d'))::text, 'false');

  -- The machine: three a week.
  PERFORM public.award_shop_points();
  PERFORM pg_temp.machine('d', 'won'), pg_temp.machine('d', 'lost'), pg_temp.machine('d', 'draw'), pg_temp.machine('d', 'won');
  PERFORM pg_temp.expect('machine', (public.award_shop_points())::text, '3');
  PERFORM pg_temp.expect('machine of the week', pg_temp.act('d', 'public.get_shop()') #>> '{week,machine}', '3');
END;
$$;

-- A team match, only for those who tipped.
DO $$
DECLARE
  v_team uuid;
  v_round uuid;
  v_match uuid;
  v_before integer := public.shop_balance(pg_temp.uid('c'));
BEGIN
  INSERT INTO public.teams (name) VALUES ('Shop team') RETURNING id INTO v_team;
  INSERT INTO public.team_rounds (week, postponed_wait_hours, finished_at) VALUES ('2030-01-07', 48, now()) RETURNING id INTO v_round;
  INSERT INTO public.team_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at, result)
  VALUES (v_round, -1, 2, 3, 4, now() - interval '3 hours', 'home');
  INSERT INTO public.team_matches (round_id, finished_at, winner_side) VALUES (v_round, now(), 1) RETURNING id INTO v_match;
  INSERT INTO public.team_match_sides (match_id, side, round_id, team_id) VALUES (v_match, 1, v_round, v_team);
  INSERT INTO public.team_entries (round_id, user_id, team_id) VALUES (v_round, pg_temp.uid('c'), v_team);
  PERFORM pg_temp.expect('team match', public.award_shop_points()::text, '1');
  PERFORM pg_temp.expect('team win', pg_temp.act('c', format('public.get_shop_reward(''team_match'', %L)', v_round))::text, '2');
  PERFORM pg_temp.expect('team balance', public.shop_balance(pg_temp.uid('c'))::text, (v_before + 2)::text);
END;
$$;

-- ---------------------------------------------------------------------------
-- Buying and showing
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_id uuid;
  v_answer jsonb;
  v_state text;
BEGIN
  v_id := pg_temp.challenge('a', 'b', 1);
  PERFORM pg_temp.expect('too expensive', pg_temp.act('a', 'public.buy_shop_item(''card_night'', 10)')::text,
                         '{"reason": "not_enough", "status": "rejected", "balance": 4}');
  PERFORM public.admin_adjust_shop_points(pg_temp.uid('a'), 21, 'test');
  PERFORM pg_temp.expect('correction once', public.admin_adjust_shop_points(pg_temp.uid('a'), 21, 'test')::text, 'false');
  PERFORM pg_temp.expect('unknown item', pg_temp.act('a', 'public.buy_shop_item(''gold'', 1)') ->> 'reason', 'not_found');
  UPDATE public.shop_items SET price = 12 WHERE code = 'card_night';
  PERFORM pg_temp.expect('another price', pg_temp.act('a', 'public.buy_shop_item(''card_night'', 10)') ->> 'price', '12');
  PERFORM pg_temp.expect('bought', pg_temp.act('a', 'public.buy_shop_item(''card_night'', 12)')::text, '{"status": "bought", "balance": 13}');
  PERFORM pg_temp.expect('bought twice', pg_temp.act('a', 'public.buy_shop_item(''card_night'', 12)')::text, '{"status": "bought", "balance": 13}');

  -- Taken out of the shop: stays with the owner, nobody else sees it.
  UPDATE public.shop_items SET is_enabled = false WHERE code = 'card_night';
  IF NOT pg_temp.act('a', 'public.get_shop()') -> 'items' @> '[{"code": "card_night", "is_owned": true, "is_used": true}]'
     OR pg_temp.act('b', 'public.get_shop()') -> 'items' @> '[{"code": "card_night"}]' THEN
    RAISE EXCEPTION 'a withdrawn item is shown wrongly';
  END IF;

  -- Both see the card of the challenger and the celebration of the winner.
  PERFORM pg_temp.act('a', 'public.buy_shop_item(''celebration_confetti'', 10)');
  v_answer := pg_temp.act('b', format('public.get_challenge(%L)', v_id)) -> 'style';
  PERFORM pg_temp.expect('style', v_answer::text,
    '{"card": "card_night", "my_phrase": null, "celebration": "celebration_confetti", "their_phrase": null}');
  PERFORM pg_temp.act('a', 'public.use_shop_item(''challenge_card'', null)');
  PERFORM pg_temp.expect('plain card', pg_temp.act('b', format('public.get_challenge(%L)', v_id)) #>> '{style,card}', NULL);
  FOREACH v_state IN ARRAY ARRAY['''celebration'', ''card_night''', '''challenge_card'', ''card_derby''', '''emoji'', null'] LOOP
    BEGIN
      PERFORM pg_temp.act('a', 'public.use_shop_item(' || v_state || ')');
      RAISE EXCEPTION 'can use %', v_state USING errcode = 'ZZ001';
    EXCEPTION WHEN invalid_parameter_value THEN RESET ROLE;
    END;
  END LOOP;

  -- One emoji each, of the own ones.
  PERFORM pg_temp.expect('not owned', pg_temp.act('b', format('public.send_challenge_phrase(%L, ''joy_1'')', v_id)) ->> 'reason', 'not_owned');
  PERFORM pg_temp.expect('not a player', pg_temp.act('c', format('public.send_challenge_phrase(%L, ''free_1'')', v_id)) ->> 'reason', 'not_found');
  PERFORM pg_temp.expect('free one', pg_temp.act('b', format('public.send_challenge_phrase(%L, ''free_1'')', v_id)) ->> 'status', 'sent');
  PERFORM pg_temp.expect('second one', pg_temp.act('b', format('public.send_challenge_phrase(%L, ''free_2'')', v_id)) ->> 'reason', 'already_sent');
  PERFORM pg_temp.expect('arrives', pg_temp.act('a', format('public.get_challenge(%L)', v_id)) #>> '{style,their_phrase}', 'free_1');
  PERFORM pg_temp.expect('told once', (SELECT count(*)::text FROM public.user_events
    WHERE user_id = pg_temp.uid('a') AND type = 'challenge' AND code = 'phrase'), '1');
  PERFORM public.admin_adjust_shop_points(pg_temp.uid('b'), 10, 'pack');
  PERFORM pg_temp.act('b', 'public.buy_shop_item(''emoji_joy'', 10)');
  v_id := pg_temp.challenge('a', 'b', 1);
  PERFORM pg_temp.expect('from a pack', pg_temp.act('b', format('public.send_challenge_phrase(%L, ''joy_6'')', v_id)) ->> 'status', 'sent');
  BEGIN
    PERFORM pg_temp.act('a', format('public.send_challenge_phrase(%L, ''Anything I want'')', v_id));
    RAISE EXCEPTION 'free text is accepted' USING errcode = 'ZZ001';
  EXCEPTION WHEN invalid_parameter_value THEN RESET ROLE;
  END;

  -- In a chat too, only the own ones. Other text between colons is only a text.
  INSERT INTO public.messages (sender_id, receiver_id, content) VALUES
    (pg_temp.uid('b'), pg_temp.uid('a'), ':joy_1:'),
    (pg_temp.uid('a'), pg_temp.uid('b'), ':free_1:'),
    (pg_temp.uid('a'), pg_temp.uid('b'), ':ok_1:'),
    (pg_temp.uid('a'), pg_temp.uid('b'), 'see :joy_1:');
  BEGIN
    INSERT INTO public.messages (sender_id, receiver_id, content) VALUES (pg_temp.uid('a'), pg_temp.uid('b'), ':joy_1:');
    RAISE EXCEPTION 'an emoji of others is sent' USING errcode = 'ZZ001';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'team_messages_check_emoji' AND tgrelid = 'public.team_messages'::regclass) THEN
    RAISE EXCEPTION 'the team chat is not checked';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- The ledger
-- ---------------------------------------------------------------------------
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM (
      SELECT balance_after, sum(amount) OVER (PARTITION BY user_id ORDER BY id) AS total FROM public.shop_ledger) l
     WHERE l.balance_after <> l.total) THEN
    RAISE EXCEPTION 'a balance is not the sum of the movements';
  END IF;
  BEGIN
    PERFORM public.post_shop_points(pg_temp.uid('c'), 'purchase', -1000, 'x');
    RAISE EXCEPTION 'the balance can go below zero' USING errcode = 'ZZ001';
  EXCEPTION WHEN sqlstate 'SH001' THEN NULL;
  END;
  BEGIN
    UPDATE public.shop_ledger SET amount = amount + 1;
    RAISE EXCEPTION 'the ledger can be rewritten' USING errcode = 'ZZ001';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    DELETE FROM public.shop_ledger;
    RAISE EXCEPTION 'the ledger can be deleted' USING errcode = 'ZZ001';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  DELETE FROM auth.users WHERE id = pg_temp.uid('a');
  IF EXISTS (SELECT 1 FROM public.shop_ledger WHERE user_id = pg_temp.uid('a'))
     OR EXISTS (SELECT 1 FROM public.user_items WHERE user_id = pg_temp.uid('a')) THEN
    RAISE EXCEPTION 'a deleted account left something in the shop';
  END IF;
END;
$$;

ROLLBACK;

\echo 'shop checks passed'
