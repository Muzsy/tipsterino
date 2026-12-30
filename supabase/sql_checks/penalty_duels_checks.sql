\echo 'penalty duels checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('d9000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'penalty_' || key, 'avatar_key', 'default',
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
CREATE FUNCTION pg_temp.start(p_key text, p_friend text, p_live boolean, p_shots text DEFAULT NULL, p_dives text DEFAULT NULL,
                              p_request uuid DEFAULT gen_random_uuid()) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.start_penalty_duel(%L, %L, %L, %L::text[], %L::text[])',
                                   p_request, pg_temp.uid(p_friend), p_live, p_shots, p_dives));
$$;
CREATE FUNCTION pg_temp.choose(p_key text, p_id text, p_turn integer, p_direction text, p_hint text DEFAULT NULL)
RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.choose_penalty(%L, %s, %L, %L)', p_id, p_turn, p_direction, p_hint));
$$;
CREATE FUNCTION pg_temp.get(p_key text, p_id text) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.get_penalty_duel(%L)', p_id));
$$;
CREATE FUNCTION pg_temp.xp(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT coalesce(sum(amount), 0)::text FROM public.xp_ledger WHERE user_id = pg_temp.uid(p_key) AND source = 'penalty';
$$;
-- The codes of the events, the oldest first.
CREATE FUNCTION pg_temp.events(p_key text, p_id text) RETURNS text LANGUAGE sql AS $$
  SELECT string_agg(code || coalesce('+' || amount, ''), ' ' ORDER BY created_at, code) FROM public.user_events
   WHERE user_id = pg_temp.uid(p_key) AND type = 'penalty' AND payload ->> 'duel_id' = p_id;
$$;

INSERT INTO public.friends (user_id, friend_id, status) VALUES (pg_temp.uid('a'), pg_temp.uid('b'), 'pending');
UPDATE public.friends SET status = 'accepted' WHERE user_id = pg_temp.uid('a');

-- Privileges, the switch, and the machine.
DO $$
DECLARE
  v_request uuid := gen_random_uuid();
  v_answer jsonb;
  v_duel jsonb;
  v_id text;
  v_name text;
  v_turn integer;
  v_won integer := 0;
  v_known boolean := false;
BEGIN
  FOREACH v_name IN ARRAY ARRAY['get_penalty_duels()', 'get_penalty_duel(uuid)', 'report_presence()',
    'get_penalty_opponents()', 'start_penalty_duel(uuid, uuid, boolean, text[], text[])',
    'answer_penalty_duel(uuid, boolean)', 'hint_penalty(uuid, integer, text)', 'choose_penalty(uuid, integer, text, text)'] LOOP
    IF has_function_privilege('anon', 'public.' || v_name, 'EXECUTE')
       OR NOT has_function_privilege('authenticated', 'public.' || v_name, 'EXECUTE') THEN
      RAISE EXCEPTION 'wrong privileges on %', v_name;
    END IF;
  END LOOP;
  FOREACH v_name IN ARRAY ARRAY['finish_penalty_duel(uuid)', 'update_penalty_duel(uuid)', 'machine_dive(uuid, text)',
    'penalty_duel_to_json(public.penalty_duels, uuid)', 'is_player_here(uuid)', 'see_player(uuid)', 'close_penalty_duels()'] LOOP
    IF has_function_privilege('authenticated', 'public.' || v_name, 'EXECUTE') THEN
      RAISE EXCEPTION 'too many privileges on %', v_name;
    END IF;
  END LOOP;
  FOREACH v_name IN ARRAY ARRAY['penalty_duels', 'penalty_kicks', 'player_presence'] LOOP
    IF has_table_privilege('authenticated', 'public.' || v_name, 'SELECT') THEN
      RAISE EXCEPTION 'too many privileges on %', v_name;
    END IF;
  END LOOP;

  PERFORM pg_temp.expect('starts switched off', public.app_setting('penalty_duels_enabled')::text, '0');
  PERFORM pg_temp.expect('off', pg_temp.start('a', NULL, false) ->> 'reason', 'not_found');
  PERFORM pg_temp.act('a', 'public.report_presence()');
  PERFORM pg_temp.expect('off, nobody is noted', (SELECT count(*) FROM public.player_presence)::text, '0');
  UPDATE public.app_settings SET value = 1 WHERE key IN ('penalty_duels_enabled', 'shop_enabled');

  v_answer := pg_temp.start('a', NULL, false, NULL, NULL, v_request);
  v_id := v_answer -> 'duel' ->> 'id';
  PERFORM pg_temp.expect('repeated', pg_temp.start('a', NULL, false, NULL, NULL, v_request) -> 'duel' ->> 'id', v_id);
  PERFORM pg_temp.expect('two left', pg_temp.act('a', 'public.get_penalty_opponents()') ->> 'machine_left', '2');
  PERFORM pg_temp.expect('the player shoots first', v_answer -> 'duel' -> 'current' ->> 'is_mine', 'true');
  PERFORM pg_temp.expect('nobody else sees it', pg_temp.get('b', v_id)::text, NULL);
  PERFORM pg_temp.expect('nobody else plays it', pg_temp.choose('b', v_id, 1, 'left') ->> 'reason', 'not_found');

  -- Three duels to their end. What the machine chose is not told before the turn is over.
  FOR i IN 1..3 LOOP
    v_duel := v_answer -> 'duel';
    v_id := v_duel ->> 'id';
    WHILE v_duel ->> 'status' = 'playing' LOOP
      IF v_duel -> 'current' ? 'shot' OR v_duel -> 'current' ? 'dive' OR v_duel -> 'current' ->> 'my_choice' IS NOT NULL THEN
        RAISE EXCEPTION 'the choice of the machine is told: %', v_duel -> 'current';
      END IF;
      v_turn := (v_duel -> 'current' ->> 'turn')::integer;
      v_duel := pg_temp.choose('a', v_id, v_turn, 'left', CASE WHEN v_turn % 2 = 1 THEN 'right' END) -> 'duel';
      PERFORM pg_temp.expect('turn counted', jsonb_array_length(v_duel -> 'kicks')::text, v_turn::text);
    END LOOP;
    PERFORM pg_temp.expect('finished', v_duel ->> 'status', 'finished');
    IF v_duel ->> 'result' = 'won' THEN
      v_won := v_won + 1;
      PERFORM pg_temp.expect('XP of a win', v_duel ->> 'xp', CASE WHEN v_won = 1 THEN '5' ELSE '0' END);
    ELSE
      PERFORM pg_temp.expect('no XP', v_duel ->> 'xp', '0');
    END IF;
    PERFORM pg_temp.expect('no news about the machine', pg_temp.events('a', v_id), NULL);
    PERFORM pg_temp.expect('TippDuck', pg_temp.act('a', format('public.get_shop_reward(''penalty'', %L)', v_id))::text, '1');
    v_answer := pg_temp.start('a', NULL, false);
  END LOOP;
  PERFORM pg_temp.expect('three a day', v_answer ->> 'reason', 'too_many_games');
  PERFORM pg_temp.expect('XP once a day', pg_temp.xp('a'), CASE WHEN v_won > 0 THEN '5' ELSE '0' END);
END $$;

-- The end of a duel, with fixed kicks. Even turns are of the machine.
CREATE FUNCTION pg_temp.result_after(p_goals text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE
  v_id uuid := gen_random_uuid();
  v_turn integer := 0;
  v_goal text;
BEGIN
  INSERT INTO public.penalty_duels (id, mode, created_by, request_id, status, expires_at)
  VALUES (v_id, 'machine', pg_temp.uid('c'), gen_random_uuid(), 'playing', now() + interval '1 day');
  PERFORM public.open_penalty_turn(v_id, 'machine', 1);
  FOREACH v_goal IN ARRAY string_to_array(p_goals, NULL) LOOP
    v_turn := v_turn + 1;
    IF (SELECT closed_at IS NOT NULL FROM public.penalty_duels WHERE id = v_id) THEN
      RETURN 'over before ' || v_turn;
    END IF;
    UPDATE public.penalty_kicks SET shot = 'left', dive = CASE v_goal WHEN '1' THEN 'right' ELSE 'left' END
     WHERE duel_id = v_id AND turn = v_turn;
    PERFORM public.resolve_penalty_turn(v_id);
  END LOOP;
  RETURN (SELECT status || coalesce(' ' || winner_side, '') FROM public.penalty_duels WHERE id = v_id);
END $$;
DO $$
BEGIN
  PERFORM pg_temp.expect('3-0 after three each', pg_temp.result_after('101010'), 'finished 1');
  PERFORM pg_temp.expect('2-0 is not enough', pg_temp.result_after('1010'), 'playing');
  PERFORM pg_temp.expect('0-3', pg_temp.result_after('010101'), 'finished 2');
  PERFORM pg_temp.expect('3-2 with one kick left', pg_temp.result_after('111101001'), 'playing');
  PERFORM pg_temp.expect('4-3 at the end', pg_temp.result_after('1111110010'), 'finished 1');
  PERFORM pg_temp.expect('5-5 goes on', pg_temp.result_after('1111111111'), 'playing');
  PERFORM pg_temp.expect('the other one still shoots', pg_temp.result_after('11111111111'), 'playing');
  PERFORM pg_temp.expect('sudden death', pg_temp.result_after('111111111110'), 'finished 1');
  PERFORM pg_temp.expect('not for ever', pg_temp.result_after(repeat('0', 30)), 'finished');
END $$;

-- Sent to a friend who is not here.
DO $$
DECLARE
  v_answer jsonb;
  v_duel jsonb;
  v_id text;
  -- The sender may have beaten the machine today.
  v_had_xp boolean := pg_temp.xp('a') <> '0';
BEGIN
  PERFORM pg_temp.expect('not a friend', pg_temp.start('a', 'c', false, '{left,left,left,left,left}', '{left,left,left,left,left}') ->> 'reason', 'not_friends');
  BEGIN
    PERFORM pg_temp.start('a', 'b', false, '{left,left,left,left}', '{left,left,left,left,left}');
    RAISE EXCEPTION 'four shots were accepted';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  v_answer := pg_temp.start('a', 'b', false, '{left,middle,right,left,middle}', '{left,left,left,left,left}');
  v_id := v_answer -> 'duel' ->> 'id';
  PERFORM pg_temp.expect('one at a time', pg_temp.start('b', 'a', false, '{left,left,left,left,left}', '{left,left,left,left,left}') ->> 'reason', 'already_open');
  PERFORM pg_temp.expect('invited', pg_temp.events('b', v_id), 'invited');
  v_duel := pg_temp.get('b', v_id);
  PERFORM pg_temp.expect('nothing is told', v_duel -> 'current' ->> 'my_choice', NULL);
  PERFORM pg_temp.expect('who answers shoots first', v_duel -> 'current' ->> 'is_mine', 'true');
  -- Shoots five times where nobody dives, and saves the first two.
  FOR i IN 1..5 LOOP
    v_duel := pg_temp.choose('b', v_id, 2 * i - 1, 'right') -> 'duel';
    PERFORM pg_temp.expect('repeated shot', jsonb_array_length(pg_temp.choose('b', v_id, 2 * i - 1, 'left') -> 'duel' -> 'kicks')::text, (2 * i - 1)::text);
    v_answer := pg_temp.get('a', v_id);
    PERFORM pg_temp.expect('the sender learns nothing', (v_answer -> 'kicks')::text || coalesce(v_answer ->> 'current', '-'), '[]-');
    v_duel := pg_temp.choose('b', v_id, 2 * i, CASE i WHEN 1 THEN 'left' WHEN 2 THEN 'middle' WHEN 3 THEN 'left' WHEN 4 THEN 'middle' ELSE 'left' END) -> 'duel';
  END LOOP;
  PERFORM pg_temp.expect('answered', v_duel ->> 'result', 'won');
  PERFORM pg_temp.expect('XP of the friend', v_duel ->> 'xp', '5');
  PERFORM pg_temp.expect('all ten are played', jsonb_array_length(pg_temp.get('a', v_id) -> 'kicks')::text, '10');
  PERFORM pg_temp.expect('the sender lost', pg_temp.events('a', v_id), 'lost');
  PERFORM pg_temp.expect('listed', pg_temp.act('a', 'public.get_penalty_duels()') -> 0 ->> 'id', v_id);
  PERFORM pg_temp.expect('nothing more today', v_duel ->> 'next_win_xp', '0');

  -- Not finished in time: the rest goes to the middle.
  v_id := pg_temp.start('a', 'b', false, '{left,left,left,left,left}', '{middle,middle,middle,middle,middle}') -> 'duel' ->> 'id';
  PERFORM pg_temp.choose('b', v_id, 1, 'left');
  UPDATE public.penalty_duels SET expires_at = now() - interval '1 minute' WHERE id = v_id::uuid;
  PERFORM public.close_penalty_duels();
  PERFORM pg_temp.expect('left in the middle', pg_temp.get('a', v_id) ->> 'result', 'won');
  PERFORM pg_temp.expect('XP of the sender', pg_temp.events('a', v_id), CASE WHEN v_had_xp THEN 'won' ELSE 'won+5' END);

  -- Nobody answered.
  v_id := pg_temp.start('a', 'b', false, '{left,left,left,left,left}', '{left,left,left,left,left}') -> 'duel' ->> 'id';
  UPDATE public.penalty_duels SET expires_at = now() - interval '1 minute' WHERE id = v_id::uuid;
  PERFORM public.close_penalty_duels();
  PERFORM pg_temp.expect('expired', pg_temp.get('a', v_id) ->> 'status', 'expired');
  PERFORM pg_temp.expect('the sender hears of it', pg_temp.events('a', v_id), 'expired');
  PERFORM pg_temp.expect('the invitation is gone', pg_temp.events('b', v_id), NULL);
END $$;

-- Live.
DO $$
DECLARE
  v_answer jsonb;
  v_id text;
BEGIN
  DELETE FROM public.player_presence;
  PERFORM pg_temp.expect('not here', pg_temp.start('a', 'b', true) ->> 'reason', 'not_here');
  PERFORM pg_temp.act('b', 'public.report_presence()');
  PERFORM pg_temp.expect('here', pg_temp.act('a', 'public.get_penalty_opponents()') -> 'friends' -> 0 ->> 'is_here', 'true');
  v_id := pg_temp.start('a', 'b', true) -> 'duel' ->> 'id';
  PERFORM pg_temp.expect('invited live', pg_temp.events('b', v_id), 'invited_live');
  PERFORM pg_temp.expect('accepted', pg_temp.act('b', format('public.answer_penalty_duel(%L, true)', v_id)) -> 'duel' ->> 'status', 'playing');

  PERFORM pg_temp.act('b', format('public.hint_penalty(%L, 1, ''left'')', v_id));
  PERFORM pg_temp.expect('only the shooter hints', pg_temp.get('b', v_id) -> 'current' ->> 'hint', NULL);
  PERFORM pg_temp.act('a', format('public.hint_penalty(%L, 1, ''left'')', v_id));
  PERFORM pg_temp.expect('the keeper hears it', pg_temp.get('b', v_id) -> 'current' ->> 'hint', 'left');
  v_answer := pg_temp.choose('a', v_id, 1, 'right');
  PERFORM pg_temp.expect('waits', jsonb_array_length(v_answer -> 'duel' -> 'kicks')::text, '0');
  IF pg_temp.get('b', v_id)::text LIKE '%right%' THEN
    RAISE EXCEPTION 'the keeper sees the shot';
  END IF;
  v_answer := pg_temp.choose('b', v_id, 1, 'left');
  PERFORM pg_temp.expect('counted', v_answer -> 'duel' -> 'kicks' -> 0 ->> 'shot', 'right');

  -- Out of time: the middle.
  UPDATE public.penalty_duels SET turn_ends_at = clock_timestamp() - interval '3 seconds' WHERE id = v_id::uuid;
  v_answer := pg_temp.get('a', v_id);
  PERFORM pg_temp.expect('the middle', (v_answer -> 'kicks' -> 1 ->> 'shot') || ' ' || (v_answer -> 'kicks' -> 1 ->> 'dive'), 'middle middle');
  -- Both left.
  UPDATE public.penalty_duels SET turn_ends_at = clock_timestamp() - interval '2 minutes' WHERE id = v_id::uuid;
  PERFORM public.close_penalty_duels();
  PERFORM pg_temp.expect('left alone', pg_temp.get('a', v_id) ->> 'status', 'expired');

  -- Whoever invited is not there any more.
  UPDATE public.app_settings SET value = 100 WHERE key = 'penalty_refusals_per_friend';
  v_id := pg_temp.start('a', 'b', true) -> 'duel' ->> 'id';
  UPDATE public.player_presence SET seen_at = now() - interval '30 seconds' WHERE user_id = pg_temp.uid('a');
  PERFORM pg_temp.expect('too late', pg_temp.act('b', format('public.answer_penalty_duel(%L, true)', v_id)) ->> 'reason', 'closed');

  -- Refused too often.
  v_id := pg_temp.start('a', 'b', true) -> 'duel' ->> 'id';
  PERFORM pg_temp.expect('declined', pg_temp.act('b', format('public.answer_penalty_duel(%L, false)', v_id)) -> 'duel' ->> 'status', 'declined');
  UPDATE public.app_settings SET value = 3 WHERE key = 'penalty_refusals_per_friend';
  PERFORM pg_temp.expect('enough for today', pg_temp.start('a', 'b', true) ->> 'reason', 'declined_today');

  -- Only for testers: the friend is one too.
  UPDATE public.app_settings SET value = 2 WHERE key = 'penalty_duels_enabled';
  PERFORM pg_temp.expect('not a tester', pg_temp.start('b', 'a', true) ->> 'reason', 'not_found');
  UPDATE public.app_settings SET value = 1 WHERE key = 'penalty_duels_enabled';

  -- A block ends what is open.
  v_id := pg_temp.start('b', 'a', false, '{left,left,left,left,left}', '{left,left,left,left,left}') -> 'duel' ->> 'id';
  INSERT INTO public.blocks (blocker_id, blocked_id) VALUES (pg_temp.uid('a'), pg_temp.uid('b'));
  PERFORM pg_temp.expect('gone', (SELECT count(*) FROM public.penalty_duels WHERE id = v_id::uuid)::text, '0');
  PERFORM pg_temp.expect('its news too', pg_temp.events('a', v_id), NULL);
END $$;

-- At most three duels a week bring TippDuck, one each.
DO $$
BEGIN
  PERFORM public.award_shop_points(pg_temp.uid('a'));
  PERFORM pg_temp.expect('TippDuck of the week',
    (SELECT count(*) || ' ' || sum(amount) FROM public.shop_ledger WHERE user_id = pg_temp.uid('a') AND type = 'penalty'), '3 3');
  PERFORM pg_temp.expect('in the shop', pg_temp.act('a', 'public.get_shop()') -> 'week' ->> 'penalties', '3');
END $$;

ROLLBACK;

\echo 'penalty duels checks: PASS'
