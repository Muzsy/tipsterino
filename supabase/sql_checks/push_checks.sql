\echo 'push checks starting...'

-- Everything runs in one transaction that is rolled back at the end, so nothing
-- is sent either.
BEGIN;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('db000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
-- Runs a query as a signed-in user. The answer or the error code.
CREATE FUNCTION pg_temp.run(p_key text, p_sql text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v_answer text;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT (' || p_sql || ')::text' INTO v_answer;
  RESET ROLE;
  RETURN v_answer;
EXCEPTION WHEN insufficient_privilege OR invalid_parameter_value OR object_not_in_prerequisite_state THEN
  RETURN SQLERRM;
END $$;
CREATE FUNCTION pg_temp.subscribe(p_key text, p_endpoint text, p_locale text DEFAULT 'hu') RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, format('public.save_push_subscription(%L, %L, %L, %L)',
    p_endpoint, repeat('k', 87), repeat('a', 22), p_locale));
$$;
CREATE FUNCTION pg_temp.write(p_from text, p_to text, p_content text) RETURNS void LANGUAGE sql AS $$
  INSERT INTO public.messages (sender_id, receiver_id, content) VALUES (pg_temp.uid(p_from), pg_temp.uid(p_to), p_content);
$$;
CREATE FUNCTION pg_temp.confirm(p_key text, p_endpoint text, p_locale text DEFAULT 'hu') RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, format('public.confirm_push_subscription(%L, %L, %L, %L)',
    p_endpoint, repeat('k', 87), repeat('a', 22), p_locale));
$$;
-- What would be sent now: "message a", with the number of browsers.
CREATE FUNCTION pg_temp.claim() RETURNS text LANGUAGE plpgsql AS $$
DECLARE v_answer text;
BEGIN
  SET LOCAL ROLE service_role;
  SELECT string_agg(concat_ws(' ', c ->> 'kind', right(c ->> 'nickname', 1), c ->> 'code', c ->> 'team_name',
                              jsonb_array_length(c -> 'subscriptions')), ', ')
    INTO v_answer FROM public.claim_pushes() c;
  RESET ROLE;
  RETURN v_answer;
END $$;

INSERT INTO auth.users (id, email_confirmed_at, raw_user_meta_data)
SELECT pg_temp.uid(key), now(), jsonb_build_object(
         'nickname', 'push_test_' || key, 'avatar_key', 'default',
         'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c', 'd']) AS key;
UPDATE public.app_settings SET value = 1 WHERE key = 'teams_enabled';
DELETE FROM public.push_queue;
DELETE FROM vault.secrets WHERE name IN ('push_public_key', 'send_push_url', 'send_push_secret');
SELECT vault.create_secret('test-key', 'push_public_key') IS NOT NULL;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_role text;
  v_function regprocedure;
  v_name text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_table_privilege(v_role, 'public.push_subscriptions', 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE')
       OR has_table_privilege(v_role, 'public.push_queue', 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE') THEN
      RAISE EXCEPTION '% can access the push tables directly', v_role;
    END IF;
    FOR v_function, v_name IN SELECT oid, proname FROM pg_proc
        WHERE pronamespace = 'public'::regnamespace AND proname LIKE '%push%' LOOP
      IF has_function_privilege(v_role, v_function, 'EXECUTE') <> (
           (v_role = 'authenticated' AND v_name IN (
             'push_public_key', 'save_push_subscription', 'confirm_push_subscription', 'check_push_subscription',
             'delete_push_subscription',
             'get_push_preferences', 'set_push_preferences'))
           OR (v_role = 'service_role' AND v_name IN ('claim_pushes', 'delete_dead_push_subscriptions'))) THEN
        RAISE EXCEPTION 'wrong privilege of % on %', v_role, v_function;
      END IF;
    END LOOP;
  END LOOP;
  IF NOT EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'retry-push') THEN
    RAISE EXCEPTION 'retry-push is not scheduled';
  END IF;
END $$;

-- ---------------------------------------------------------------------------
-- Subscribing
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_apple text := 'https://web.push.apple.com/QOneFhvD';
  v_google text := 'https://fcm.googleapis.com/fcm/send/abc:DEF_1-2';
  v_bad text;
BEGIN
  UPDATE public.app_settings SET value = 0 WHERE key = 'push_enabled';
  PERFORM pg_temp.expect('key while off', pg_temp.run('b', 'public.push_public_key()'), NULL);
  PERFORM pg_temp.expect('subscribing while off', pg_temp.subscribe('b', v_apple), 'push_disabled');
  UPDATE public.app_settings SET value = 1 WHERE key = 'push_enabled';
  PERFORM pg_temp.expect('key', pg_temp.run('b', 'public.push_public_key()'), 'test-key');

  -- The server must not be sent to any other address.
  FOREACH v_bad IN ARRAY ARRAY[
    'http://fcm.googleapis.com/x', 'https://example.com/x', 'https://fcm.googleapis.com.example.com/x',
    'https://fcm.googleapis.com@example.com/x', 'https://evilpush.apple.com/x', 'https://fcm.googleapis.com:80/x',
    'https://localhost/push.apple.com/', E'https://web.push.apple.com/x\ny', 'https://web.push.apple.com/'
  ] LOOP
    PERFORM pg_temp.expect('address ' || v_bad, pg_temp.subscribe('b', v_bad), 'invalid_subscription');
  END LOOP;
  PERFORM pg_temp.expect('language', pg_temp.subscribe('b', v_apple, 'hungarian'), 'invalid_subscription');

  PERFORM pg_temp.expect('apple', pg_temp.subscribe('b', v_apple), '');
  PERFORM pg_temp.expect('google', pg_temp.subscribe('b', v_google), '');
  PERFORM pg_temp.expect('mozilla', pg_temp.subscribe('b', 'https://updates.push.services.mozilla.com/wpush/v2/x'), '');
  PERFORM pg_temp.expect('microsoft', pg_temp.subscribe('b', 'https://wns2-par02p.notify.windows.com/w/?token=x%3d'), '');

  PERFORM pg_temp.expect('own', pg_temp.run('b', format('public.check_push_subscription(%L, ''en'')', v_apple)), 'true');
  PERFORM pg_temp.expect('language follows',
    (SELECT locale FROM public.push_subscriptions WHERE endpoint = v_apple), 'en');
  PERFORM pg_temp.expect('of another user', pg_temp.run('c', format('public.check_push_subscription(%L, ''hu'')', v_apple)), 'false');
  PERFORM pg_temp.run('c', format('public.delete_push_subscription(%L)', v_apple));
  PERFORM pg_temp.expect('another user cannot delete it',
    pg_temp.run('b', format('public.check_push_subscription(%L, ''hu'')', v_apple)), 'true');

  -- The next user of the same browser.
  PERFORM pg_temp.subscribe('c', v_google);
  PERFORM pg_temp.expect('taken over', pg_temp.run('b', format('public.check_push_subscription(%L, ''hu'')', v_google)), 'false');
  PERFORM pg_temp.run('c', format('public.delete_push_subscription(%L)', v_google));
  PERFORM pg_temp.expect('deleted', pg_temp.run('c', format('public.check_push_subscription(%L, ''hu'')', v_google)), 'false');

  FOR i IN 1..12 LOOP
    PERFORM pg_temp.subscribe('d', v_apple || i);
  END LOOP;
  PERFORM pg_temp.expect('at most 10 browsers',
    (SELECT count(*)::text FROM public.push_subscriptions WHERE user_id = pg_temp.uid('d')), '10');
  PERFORM pg_temp.expect('the newest stays', pg_temp.run('d', format('public.check_push_subscription(%L, ''hu'')', v_apple || 12)), 'true');

  DELETE FROM public.push_subscriptions WHERE user_id = pg_temp.uid('d');

  -- A browser that is silent for long is forgotten once another one shows up.
  PERFORM pg_temp.subscribe('d', v_apple || 'old');
  PERFORM pg_temp.subscribe('d', v_apple || 'tablet');
  PERFORM pg_temp.subscribe('d', v_apple || 'phone');
  UPDATE public.push_subscriptions SET seen_on = current_date - 31 WHERE endpoint IN (v_apple || 'old', v_apple);
  UPDATE public.push_subscriptions SET seen_on = current_date - 30 WHERE endpoint = v_apple || 'tablet';
  PERFORM pg_temp.expect('still there', pg_temp.confirm('d', v_apple || 'phone'), 'true');
  PERFORM pg_temp.expect('only the old one is forgotten', (SELECT string_agg(substr(endpoint, length(v_apple) + 1), ' ' ORDER BY endpoint)
    FROM public.push_subscriptions WHERE user_id = pg_temp.uid('d')), 'phone tablet');
  PERFORM pg_temp.expect('not those of others', (SELECT count(*)::text FROM public.push_subscriptions WHERE endpoint = v_apple), '1');
  PERFORM pg_temp.expect('it comes back when it is opened', pg_temp.confirm('d', v_apple || 'old'), 'true');
  PERFORM pg_temp.expect('all three', (SELECT count(*)::text FROM public.push_subscriptions WHERE user_id = pg_temp.uid('d')), '3');
  -- The only browser stays, however long it is silent.
  PERFORM pg_temp.expect('the only one', pg_temp.confirm('b', v_apple, 'en'), 'true');
  PERFORM pg_temp.expect('its day and language', (SELECT locale || (seen_on = current_date)
    FROM public.push_subscriptions WHERE endpoint = v_apple), 'entrue');
  PERFORM pg_temp.expect('nobody takes it over so', pg_temp.confirm('c', v_apple), 'false');
  PERFORM pg_temp.expect('nor with a bad address', pg_temp.confirm('d', 'https://example.com/x'), 'invalid_subscription');

  PERFORM public.delete_dead_push_subscriptions(ARRAY(
    SELECT endpoint FROM public.push_subscriptions WHERE user_id = pg_temp.uid('d') OR endpoint <> v_apple));
  PERFORM pg_temp.expect('dead ones', (SELECT count(*)::text FROM public.push_subscriptions
    WHERE user_id IN (pg_temp.uid('b'), pg_temp.uid('d'))), '1');
END $$;

-- ---------------------------------------------------------------------------
-- What is sent. b and c have a browser, a and d do not.
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_team uuid;
BEGIN
  PERFORM pg_temp.subscribe('c', 'https://web.push.apple.com/c');

  -- One message out of a series, until it is read.
  PERFORM pg_temp.write('a', 'b', 'one');
  PERFORM pg_temp.write('a', 'b', 'two');
  PERFORM pg_temp.write('b', 'a', 'to somebody without a browser');
  PERFORM pg_temp.expect('one for a conversation', pg_temp.claim(), 'message a 1');
  PERFORM pg_temp.expect('only once', pg_temp.claim(), NULL);
  PERFORM pg_temp.write('a', 'b', 'three');
  PERFORM pg_temp.expect('not while the earlier ones are unread', pg_temp.claim(), NULL);
  PERFORM pg_temp.write('c', 'b', 'from another');
  PERFORM pg_temp.expect('another conversation', pg_temp.claim(), 'message c 1');
  UPDATE public.messages SET read_at = now() WHERE receiver_id = pg_temp.uid('b');
  PERFORM pg_temp.write('a', 'b', 'four');
  UPDATE public.messages SET read_at = now() WHERE receiver_id = pg_temp.uid('b');
  PERFORM pg_temp.expect('seen on the open page', pg_temp.claim(), NULL);
  PERFORM pg_temp.write('a', 'b', 'five');
  PERFORM pg_temp.expect('after reading', pg_temp.claim(), 'message a 1');
  UPDATE public.messages SET created_at = now() - interval '23 hours' WHERE receiver_id = pg_temp.uid('b');
  PERFORM pg_temp.write('a', 'b', 'six');
  PERFORM pg_temp.expect('not hours later', pg_temp.claim(), NULL);
  UPDATE public.messages SET created_at = now() - interval '25 hours' WHERE receiver_id = pg_temp.uid('b');
  PERFORM pg_temp.write('a', 'b', 'seven');
  PERFORM pg_temp.expect('a day later again', pg_temp.claim(), 'message a 1');

  -- Friend requests.
  INSERT INTO public.friends (user_id, friend_id, status) VALUES
    (pg_temp.uid('a'), pg_temp.uid('b'), 'pending'), (pg_temp.uid('d'), pg_temp.uid('b'), 'pending'),
    (pg_temp.uid('a'), pg_temp.uid('c'), 'accepted');
  UPDATE public.friends SET status = 'accepted' WHERE user_id = pg_temp.uid('d');
  PERFORM pg_temp.expect('unanswered request', pg_temp.claim(), 'friend_request a 1');

  -- Challenges, but not the other events.
  INSERT INTO public.user_events (user_id, type, code, amount, payload) VALUES
    (pg_temp.uid('b'), 'challenge', 'won', 30, '{"challenge_id": "x"}'),
    (pg_temp.uid('b'), 'tippcoin_credit', 'daily_bonus', 50, NULL);
  PERFORM pg_temp.expect('challenge', pg_temp.claim(), 'challenge won 1');

  -- The team.
  v_team := (pg_temp.run('a', 'public.create_team(''Push team'')')::jsonb -> 'team' ->> 'id')::uuid;
  PERFORM pg_temp.run('a', format('public.invite_to_team(%L)', pg_temp.uid('c')));
  PERFORM pg_temp.expect('invitation', pg_temp.claim(), 'team_invitation a Push team 1');
  PERFORM pg_temp.run('a', format('public.invite_to_team(%L)', pg_temp.uid('b')));
  INSERT INTO public.team_members (team_id, user_id) VALUES (v_team, pg_temp.uid('b')), (v_team, pg_temp.uid('c'));
  PERFORM pg_temp.expect('nothing about joining', pg_temp.claim(), NULL);
  PERFORM pg_temp.run('a', 'public.send_team_message(''hello'')');
  PERFORM pg_temp.run('a', 'public.send_team_message(''again'')');
  PERFORM pg_temp.expect('one for each member',
    pg_temp.claim(), 'team_message a Push team 1, team_message a Push team 1');
  UPDATE public.team_messages SET created_at = now() - interval '23 hours' WHERE team_id = v_team;
  UPDATE public.team_members SET joined_at = now() - interval '2 days' WHERE team_id = v_team;
  PERFORM pg_temp.run('a', 'public.send_team_message(''hours later'')');
  PERFORM pg_temp.expect('the team is not repeated hours later', pg_temp.claim(), NULL);
  UPDATE public.team_messages SET created_at = now() - interval '25 hours' WHERE team_id = v_team;
  PERFORM pg_temp.run('a', 'public.send_team_message(''a day later'')');
  PERFORM pg_temp.expect('the team a day later again',
    pg_temp.claim(), 'team_message a Push team 1, team_message a Push team 1');
  INSERT INTO public.blocks (blocker_id, blocked_id) VALUES (pg_temp.uid('b'), pg_temp.uid('c'));
  UPDATE public.team_members SET chat_read_seq = (SELECT max(seq) FROM public.team_messages) WHERE team_id = v_team;
  PERFORM pg_temp.run('c', 'public.send_team_message(''from a blocked one'')');
  PERFORM pg_temp.expect('nothing from a blocked one', pg_temp.claim(), NULL);

  -- Switched off, nothing gets into the queue.
  UPDATE public.app_settings SET value = 0 WHERE key = 'push_enabled';
  UPDATE public.messages SET read_at = now() WHERE receiver_id = pg_temp.uid('b');
  PERFORM pg_temp.write('a', 'b', 'off');
  PERFORM pg_temp.expect('switched off', (SELECT count(*)::text FROM public.push_queue), '0');
  UPDATE public.app_settings SET value = 1 WHERE key = 'push_enabled';

  -- Old ones are not sent.
  PERFORM pg_temp.write('c', 'b', 'late');
  UPDATE public.push_queue SET created_at = now() - interval '2 hours';
  PERFORM public.retry_push();
  PERFORM pg_temp.expect('too old', (SELECT count(*)::text FROM public.push_queue), '0');
END $$;

-- ---------------------------------------------------------------------------
-- About the own game
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_noon timestamptz := (SELECT starts_at + interval '12 hours' FROM public.period_bounds('day', now()));
BEGIN
  UPDATE public.app_settings SET value = 0 WHERE key = 'game_push_enabled';
  PERFORM pg_temp.expect('choices while off', pg_temp.run('b', 'public.get_push_preferences()'), NULL);
  UPDATE public.app_settings SET value = 1 WHERE key IN ('game_push_enabled', 'daily_question_enabled');
  UPDATE public.app_settings SET value = 0 WHERE key IN ('machine_enabled', 'teams_enabled');
  PERFORM pg_temp.expect('nothing is on at first',
    pg_temp.run('b', 'public.get_push_preferences()'), '{"tickets": false, "reminders": false}');

  INSERT INTO public.user_events (user_id, type, code, amount) VALUES (pg_temp.uid('b'), 'ticket_settled', 'won', 10);
  PERFORM pg_temp.expect('not asked for', pg_temp.claim(), NULL);
  UPDATE public.user_events SET read_at = now() WHERE user_id = pg_temp.uid('b');
  PERFORM pg_temp.run('b', 'public.set_push_preferences(p_tickets => true)');
  PERFORM pg_temp.run('b', 'public.set_push_preferences(p_reminders => true)');
  PERFORM pg_temp.expect('both', pg_temp.run('b', 'public.get_push_preferences()'), '{"tickets": true, "reminders": true}');
  INSERT INTO public.user_events (user_id, type, code, amount) VALUES
    (pg_temp.uid('b'), 'ticket_settled', 'won', 10), (pg_temp.uid('b'), 'ticket_settled', 'lost', 0),
    (pg_temp.uid('c'), 'ticket_settled', 'won', 10);
  PERFORM pg_temp.expect('one for tickets settled together', pg_temp.claim(), 'ticket 1');

  -- The question of the day.
  DELETE FROM public.daily_questions WHERE status = 'open' OR day = public.game_day(now());
  INSERT INTO public.leagues (id, name, sort_order) VALUES (-99, 'Push league', 99);
  INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
  VALUES (-99, -99, 2026, now() + interval '2 hours', 'NS', 'A', 'B');
  INSERT INTO public.daily_questions (day, fixture_id, kind, closes_at)
  VALUES (public.game_day(now()), -99, 'both_score', now() + interval '2 hours');
  PERFORM pg_temp.expect('due', public.due_reminder(pg_temp.uid('b')), 'daily_question');
  PERFORM pg_temp.expect('not long before', public.due_reminder(pg_temp.uid('b'), now() - interval '2 hours'), NULL);
  UPDATE public.daily_questions SET closes_at = v_noon + interval '1 hour' WHERE status = 'open';
  PERFORM public.queue_reminders(v_noon - interval '4 hours');
  PERFORM public.queue_reminders(v_noon + interval '10 hours');
  PERFORM pg_temp.expect('not at night', (SELECT count(*)::text FROM public.push_queue), '0');
  PERFORM public.queue_reminders(v_noon);
  PERFORM public.queue_reminders(v_noon + interval '10 minutes');
  PERFORM pg_temp.expect('one a day, only for who asked', (SELECT string_agg(kind || user_id, ',') FROM public.push_queue),
    'reminder' || pg_temp.uid('b'));
  UPDATE public.daily_questions SET closes_at = now() + interval '1 hour' WHERE status = 'open';
  PERFORM pg_temp.expect('reminder', pg_temp.claim(), 'reminder daily_question 1');
  INSERT INTO public.push_queue (user_id, kind, ref_id) VALUES (pg_temp.uid('b'), 'reminder', pg_temp.uid('b'));
  INSERT INTO public.daily_question_answers (question_id, user_id, answer)
  SELECT id, pg_temp.uid('b'), 'yes' FROM public.daily_questions WHERE status = 'open';
  PERFORM pg_temp.expect('answered meanwhile', pg_temp.claim(), NULL);
END $$;

ROLLBACK;

\echo 'push checks: PASS'
