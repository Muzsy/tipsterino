\echo 'cups checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('d9000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'cup_player_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c', 'd', 'e', 'f']) AS key;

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
CREATE FUNCTION pg_temp.cup(p_key text, p_id uuid) RETURNS jsonb LANGUAGE sql AS $$
  SELECT c FROM jsonb_array_elements(pg_temp.act(p_key, 'public.list_cups()')) AS c WHERE c ->> 'id' = p_id::text;
$$;
CREATE FUNCTION pg_temp.create_cup(p_key text, p_rhythm text, p_length integer, p_request uuid DEFAULT gen_random_uuid())
RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.create_cup(%L, %L, 2, %L, %s)', p_request, 'Iroda kupa', p_rhythm, p_length));
$$;
-- The same outcome on every match of the round.
CREATE FUNCTION pg_temp.tip(p_key text, p_round uuid, p_outcome text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.submit_cup_tips(%L, %L)', p_round, (
    SELECT jsonb_agg(jsonb_build_object('fixture_id', fixture_id, 'outcome', p_outcome))
      FROM public.cup_round_fixtures WHERE round_id = p_round))) #>> '{}';
$$;
-- The home teams win every match of the round, three hours ago.
CREATE FUNCTION pg_temp.play(p_round uuid) RETURNS jsonb LANGUAGE sql AS $$
  UPDATE public.fixtures SET kickoff_at = now() - interval '3 hours', status = 'FT', home_goals = 1, away_goals = 0
   WHERE id IN (SELECT fixture_id FROM public.cup_round_fixtures WHERE round_id = p_round);
  UPDATE public.cup_round_fixtures SET original_kickoff_at = now() - interval '3 hours' WHERE round_id = p_round;
  UPDATE public.cup_tips SET submitted_at = now() - interval '9 hours' WHERE round_id = p_round;
  SELECT public.settle_cup_rounds();
$$;
CREATE FUNCTION pg_temp.last_round(p_cup uuid) RETURNS uuid LANGUAGE sql AS $$
  SELECT id FROM public.cup_rounds WHERE cup_id = p_cup ORDER BY number DESC LIMIT 1;
$$;
-- "nickname points place", in the order of the table.
CREATE FUNCTION pg_temp.standing(p_cup jsonb) RETURNS text LANGUAGE sql AS $$
  SELECT string_agg(concat_ws(' ', right(p ->> 'nickname', 1), (p ->> 'points')::numeric::float, p ->> 'place'), ', ' ORDER BY n)
    FROM jsonb_array_elements(p_cup -> 'players') WITH ORDINALITY AS t(p, n);
$$;

UPDATE public.leagues SET is_enabled = false;
INSERT INTO public.leagues (id, name) VALUES (-1, 'Cup test league');
-- Six matches on each of the next 40 days, at 15:00.
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
SELECT -(d * 10 + n), -1, 2030, (public.game_day(now()) + d + time '15:00') at time zone 'Europe/Budapest', 'NS', 'Home', 'Away'
  FROM generate_series(1, 40) AS d, generate_series(1, 6) AS n;
INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at, synced_at)
SELECT id, 7, 2, 3, 4, now() + interval '60 days', now() + interval '60 days' FROM public.fixtures WHERE league_id = -1;
INSERT INTO public.friends (user_id, friend_id, status)
SELECT pg_temp.uid('a'), pg_temp.uid(k), 'accepted' FROM unnest(ARRAY['b', 'c', 'd']) AS k;

DO $$
DECLARE
  v_request uuid := gen_random_uuid();
  -- 12:00 of the next Wednesday, at least a day from now.
  v_wednesday timestamptz := (date_trunc('week', (now() + interval '6 days') at time zone 'Europe/Budapest')
                              + interval '2 days 12 hours') at time zone 'Europe/Budapest';
  v_noon timestamptz := (public.game_day(now()) + time '12:00') at time zone 'Europe/Budapest';
  v_cup jsonb;
  v_id uuid;
  v_round uuid;
  v_code text;
  n integer;
BEGIN
  IF has_function_privilege('anon', 'public.list_cups()', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.cup_to_json(uuid, uuid)', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.open_cup_rounds(timestamptz)', 'EXECUTE')
     OR has_table_privilege('authenticated', 'public.cup_tips', 'SELECT') THEN
    RAISE EXCEPTION 'too many privileges';
  END IF;
  PERFORM pg_temp.expect('starts switched off', public.app_setting('cups_enabled')::text, '0');
  BEGIN
    PERFORM pg_temp.act('a', 'public.list_cups()');
    RAISE EXCEPTION 'cups work while switched off';
  EXCEPTION WHEN object_not_in_prerequisite_state THEN NULL;
  END;
  UPDATE public.app_settings SET value = 1 WHERE key = 'cups_enabled';

  -- Organising.
  PERFORM pg_temp.expect('name', pg_temp.act('a', format('public.create_cup(%L, %L, 1, %L, 4)', v_request, 'x', 'week')) ->> 'reason', 'invalid_name');
  BEGIN
    PERFORM pg_temp.create_cup('a', 'day', 4);
    RAISE EXCEPTION 'a daily cup of 4 days';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  v_cup := pg_temp.create_cup('a', 'week', 2, v_request) -> 'cup';
  v_id := (v_cup ->> 'id')::uuid;
  v_code := v_cup ->> 'code';
  PERFORM pg_temp.expect('repeated', pg_temp.create_cup('a', 'week', 2, v_request) -> 'cup' ->> 'id', v_id::text);
  PERFORM pg_temp.create_cup('a', 'day', 5);
  PERFORM pg_temp.expect('third cup', pg_temp.create_cup('a', 'week', 2) ->> 'reason', 'too_many_cups');
  DELETE FROM public.cups WHERE id <> v_id;

  -- Inviting: friends in the app, others by the link.
  PERFORM pg_temp.expect('friend', pg_temp.act('a', format('public.invite_to_cup(%L, %L)', v_id, pg_temp.uid('b'))) #>> '{}', 'invited');
  PERFORM pg_temp.expect('stranger', pg_temp.act('a', format('public.invite_to_cup(%L, %L)', v_id, pg_temp.uid('e'))) #>> '{}', 'unavailable');
  PERFORM pg_temp.expect('not the organiser', pg_temp.act('b', format('public.invite_to_cup(%L, %L)', v_id, pg_temp.uid('c'))) #>> '{}', 'closed');
  PERFORM pg_temp.act('a', format('public.invite_to_cup(%L, %L)', v_id, pg_temp.uid(k))) FROM unnest(ARRAY['c', 'd']) AS k;
  PERFORM pg_temp.expect('event', (SELECT code || ' ' || (payload ->> 'cup_name') FROM public.user_events
                                    WHERE user_id = pg_temp.uid('b') AND type = 'cup'), 'invited Iroda kupa');
  PERFORM pg_temp.expect('invited', concat_ws(' ', pg_temp.cup('b', v_id) ->> 'has_joined', pg_temp.cup('b', v_id) ->> 'code'), 'false');
  PERFORM pg_temp.expect('declined', pg_temp.act('d', format('public.answer_cup_invitation(%L, false)', v_id)) #>> '{}', 'declined');
  PERFORM pg_temp.expect('gone for the one', pg_temp.cup('d', v_id)::text, NULL);
  PERFORM pg_temp.expect('kept from the organiser', jsonb_array_length(pg_temp.cup('a', v_id) -> 'invited')::text, '3');
  PERFORM pg_temp.act(k, format('public.answer_cup_invitation(%L, true)', v_id)) FROM unnest(ARRAY['b', 'c']) AS k;
  PERFORM pg_temp.expect('no invitation', pg_temp.act('f', format('public.answer_cup_invitation(%L, true)', v_id)) #>> '{}', 'invalid');

  -- Three are not enough.
  PERFORM pg_temp.expect('too few', public.open_cup_rounds(v_wednesday) ->> 'opened', '0');
  PERFORM pg_temp.expect('page of the link', public.get_invite(v_code) ->> 'cup_name', 'Iroda kupa');
  INSERT INTO public.blocks (blocker_id, blocked_id) VALUES (pg_temp.uid('c'), pg_temp.uid('f'));
  PERFORM pg_temp.expect('blocked', pg_temp.act('f', format('public.join_cup(%L)', v_code)) ->> 'status', 'invalid');
  PERFORM pg_temp.expect('by the link', pg_temp.act('e', format('public.join_cup(%L)', v_code)) ->> 'status', 'joined');

  -- The first round opens at most on Thursday.
  PERFORM pg_temp.expect('Monday', public.open_cup_rounds(v_wednesday - interval '2 days') ->> 'opened', '0');
  PERFORM pg_temp.expect('Friday', public.open_cup_rounds(v_wednesday + interval '2 days') ->> 'opened', '0');
  PERFORM pg_temp.expect('Wednesday', public.open_cup_rounds(v_wednesday)::text, '{"failed": 0, "opened": 1}');
  PERFORM pg_temp.expect('once a week', public.open_cup_rounds(v_wednesday + interval '1 day') ->> 'opened', '0');
  v_round := pg_temp.last_round(v_id);
  PERFORM pg_temp.expect('matches', (SELECT count(*)::text FROM public.cup_round_fixtures WHERE round_id = v_round), '5');
  PERFORM pg_temp.expect('nothing awaited yet', (SELECT count(*)::text FROM public.awaited_matches), '0');

  -- Tipping. a: 5 hits of 2.00, b: nothing, c and e: missed.
  PERFORM pg_temp.expect('tip', pg_temp.tip('a', v_round, 'draw'), 'saved');
  PERFORM pg_temp.expect('changed', pg_temp.tip('a', v_round, 'home'), 'saved');
  PERFORM pg_temp.expect('tip of b', pg_temp.tip('b', v_round, 'away'), 'saved');
  PERFORM pg_temp.expect('not a player', pg_temp.tip('d', v_round, 'home'), 'not_found');
  PERFORM pg_temp.expect('awaited', (SELECT count(*)::text FROM public.awaited_matches), '5');
  PERFORM pg_temp.expect('others are hidden', pg_temp.act('b', format('public.get_cup_round(%L)', v_round)) #>> '{matches,0,tips}', NULL);
  PERFORM pg_temp.expect('not for others', pg_temp.act('d', format('public.get_cup_round(%L)', v_round))::text, NULL);
  PERFORM pg_temp.expect('reminder', public.due_reminder(pg_temp.uid('c'), public.cup_round_closes_at(v_round) - interval '1 hour'), 'cup');
  PERFORM pg_temp.expect('no reminder', public.due_reminder(pg_temp.uid('a'), public.cup_round_closes_at(v_round) - interval '1 hour'), NULL);

  PERFORM pg_temp.expect('first round over', pg_temp.play(v_round)::text, '{"failed": 0, "finished": 1}');
  PERFORM pg_temp.expect('tips are shown', pg_temp.act('b', format('public.get_cup_round(%L)', v_round)) #>> '{matches,0,tips,0,outcome}', 'home');
  PERFORM pg_temp.expect('too late to tip', pg_temp.tip('c', v_round, 'home'), 'closed');
  PERFORM pg_temp.expect('too late to join', pg_temp.act('d', format('public.answer_cup_invitation(%L, true)', v_id)) #>> '{}', 'closed');
  -- One round only: nothing is dropped.
  PERFORM pg_temp.expect('table', pg_temp.standing(pg_temp.cup('b', v_id)), 'a 10 1, b 0 2, c 0 2, e 0 2');

  -- The second round is the last. b catches up, and the weakest round goes.
  PERFORM public.open_cup_rounds(v_wednesday + interval '7 days');
  v_round := pg_temp.last_round(v_id);
  PERFORM pg_temp.tip('b', v_round, 'home');
  PERFORM pg_temp.tip('a', v_round, 'draw');
  PERFORM pg_temp.play(v_round);
  PERFORM pg_temp.expect('over', pg_temp.standing(pg_temp.cup('a', v_id)), 'a 10 1, b 10 1, c 0 3, e 0 3');
  PERFORM pg_temp.expect('dropped', pg_temp.cup('b', v_id) #>> '{rounds,0,is_dropped}', 'true');
  PERFORM pg_temp.expect('names on the trophy', pg_temp.cup('c', v_id) #>> '{history,0,winners}', '["cup_player_a", "cup_player_b"]');
  PERFORM pg_temp.expect('events', (SELECT string_agg(right(p.nickname, 1) || ' ' || e.code || ' ' || e.amount, ', ' ORDER BY p.nickname)
      FROM public.user_events e JOIN public.profiles p ON p.id = e.user_id
     WHERE e.type = 'cup' AND e.code IN ('won', 'over')), 'a won 1, b won 1, c over 3, e over 3');
  PERFORM pg_temp.expect('on the profile', pg_temp.act('c', format('public.get_cup_wins(%L)', pg_temp.uid('a'))) #>> '{0,trophy}', '2');
  PERFORM pg_temp.expect('no XP', (SELECT count(*)::text FROM public.xp_ledger WHERE user_id = pg_temp.uid('a')), '0');
  PERFORM pg_temp.expect('the link ends', pg_temp.act('f', format('public.join_cup(%L)', v_code)) ->> 'status', 'invalid');

  -- The next edition invites everybody, once.
  PERFORM pg_temp.expect('only the organiser', pg_temp.act('b', format('public.repeat_cup(%L)', v_id)) ->> 'reason', 'not_found');
  v_cup := pg_temp.act('a', format('public.repeat_cup(%L)', v_id)) -> 'cup';
  PERFORM pg_temp.expect('second edition', concat_ws(' ', v_cup ->> 'edition', jsonb_array_length(v_cup -> 'invited')), '2 3');
  PERFORM pg_temp.expect('repeated', pg_temp.act('a', format('public.repeat_cup(%L)', v_id)) #>> '{cup,id}', v_cup ->> 'id');
  PERFORM pg_temp.expect('called off by the organiser', pg_temp.act('a', format('public.leave_cup(%L)', v_cup ->> 'id'))::text, 'true');
  PERFORM pg_temp.expect('gone', pg_temp.cup('b', (v_cup ->> 'id')::uuid)::text, NULL);

  -- A daily cup: tomorrow first, from 10:00 of the day before.
  UPDATE public.fixtures SET status = 'NS',
         kickoff_at = (public.game_day(now()) + (-id / 10)::integer + time '15:00') at time zone 'Europe/Budapest'
   WHERE league_id = -1;
  v_cup := pg_temp.create_cup('b', 'day', 14) -> 'cup';
  v_id := (v_cup ->> 'id')::uuid;
  PERFORM pg_temp.act(k, format('public.join_cup(%L)', v_cup ->> 'code')) FROM unnest(ARRAY['a', 'c', 'e']) AS k;
  PERFORM pg_temp.expect('morning', public.open_cup_rounds(v_noon - interval '3 hours') ->> 'opened', '0');
  FOR n IN 1..14 LOOP
    -- The fifth day has too few matches, so the cup lasts a day longer.
    IF n = 5 THEN
      UPDATE public.odds SET synced_at = now() - interval '30 days' WHERE -fixture_id / 10 = 5;
      PERFORM pg_temp.expect('a day without matches', public.open_cup_rounds(v_noon + interval '4 days') ->> 'opened', '0');
    END IF;
    PERFORM public.open_cup_rounds(v_noon + make_interval(days => n - 1 + (n >= 5)::integer));
    v_round := pg_temp.last_round(v_id);
    PERFORM pg_temp.expect('day', (SELECT concat_ws(' ', number, starts_on - public.game_day(now())) FROM public.cup_rounds WHERE id = v_round),
                           concat_ws(' ', n, n + (n >= 5)::integer));
    PERFORM pg_temp.tip('a', v_round, 'home');
    IF n > 2 THEN PERFORM pg_temp.tip('c', v_round, 'home'); END IF;
    IF n = 14 THEN
      -- The account of the organiser and leaving do not stop it.
      DELETE FROM auth.users WHERE id = pg_temp.uid('b');
      PERFORM pg_temp.expect('left', pg_temp.act('e', format('public.leave_cup(%L)', v_id))::text, 'true');
    END IF;
    PERFORM pg_temp.play(v_round);
  END LOOP;
  -- 14 rounds of 6 points: two of a's are dropped, and c missed two in one part.
  PERFORM pg_temp.expect('daily cup', pg_temp.standing(pg_temp.cup('a', v_id)), 'a 72 1, c 66 2');

  -- Without enough players it is called off.
  v_id := (pg_temp.create_cup('c', 'week', 4) #>> '{cup,id}')::uuid;
  PERFORM public.open_cup_rounds(now() + interval '15 days');
  PERFORM pg_temp.expect('called off', (SELECT count(*)::text FROM public.cups WHERE id = v_id), '0');
END $$;

ROLLBACK;
\echo 'cups checks OK'
