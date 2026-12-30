\echo 'new player notice checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('ab000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
CREATE FUNCTION pg_temp.sign_up(p_key text, p_confirmed boolean DEFAULT true) RETURNS void LANGUAGE sql AS $$
  INSERT INTO auth.users (id, email, email_confirmed_at, raw_user_meta_data)
  VALUES (pg_temp.uid(p_key), 'notice_' || p_key || '@example.com', CASE WHEN p_confirmed THEN now() END,
          jsonb_build_object('nickname', 'notice_' || p_key, 'avatar_key', 'default',
                             'consents', '["adult","terms","privacy"]'::jsonb));
$$;
-- Who was told of whom, like "a:c".
CREATE FUNCTION pg_temp.told() RETURNS text LANGUAGE sql AS $$
  SELECT string_agg(right(user_id::text, 1) || ':' || right(payload ->> 'nickname', 1), ', '
                    ORDER BY user_id, payload ->> 'nickname')
    FROM public.user_events
   WHERE type = 'new_player' AND user_id::text LIKE 'ab000000-%';
$$;
CREATE FUNCTION pg_temp.claim() RETURNS text LANGUAGE sql AS $$
  SELECT string_agg(concat_ws(' ', c ->> 'kind', c ->> 'nickname'), ', ') FROM public.claim_pushes() c;
$$;

DO $$
DECLARE
  v_role text;
  v_name text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    FOREACH v_name IN ARRAY ARRAY['tell_admins_of_new_player', 'forget_new_player', 'push_new_player'] LOOP
      IF has_function_privilege(v_role, 'public.' || v_name || '()', 'EXECUTE') THEN
        RAISE EXCEPTION '% can run %', v_role, v_name;
      END IF;
    END LOOP;
  END LOOP;

  PERFORM pg_temp.sign_up('a');
  PERFORM pg_temp.sign_up('b');
  INSERT INTO public.staff (user_id, role) VALUES (pg_temp.uid('a'), 'admin'), (pg_temp.uid('b'), 'moderator');
  UPDATE public.app_settings SET value = 1 WHERE key = 'push_enabled';
  INSERT INTO public.push_subscriptions (endpoint, user_id, p256dh, auth, locale)
  SELECT 'https://web.push.apple.com/' || k, pg_temp.uid(k), 'k', 'a', 'hu' FROM unnest(ARRAY['a', 'b']) k;
  DELETE FROM public.push_queue;

  -- Only the admin, and only once the address is confirmed.
  PERFORM pg_temp.sign_up('c', false);
  PERFORM pg_temp.expect('not confirmed', pg_temp.told(), NULL);
  UPDATE auth.users SET email_confirmed_at = now() WHERE id = pg_temp.uid('c');
  PERFORM pg_temp.expect('confirmed', pg_temp.told(), 'a:c');
  UPDATE auth.users SET email_confirmed_at = now() + interval '1 second', last_sign_in_at = now()
   WHERE id = pg_temp.uid('c');
  PERFORM pg_temp.expect('once', pg_temp.told(), 'a:c');
  PERFORM pg_temp.expect('push', pg_temp.claim(), 'new_player notice_c');

  -- The list has everybody, the browser is told again only after reading.
  PERFORM pg_temp.sign_up('d');
  PERFORM pg_temp.expect('second', pg_temp.told(), 'a:c, a:d');
  PERFORM pg_temp.expect('no second push', pg_temp.claim(), NULL);
  UPDATE public.user_events SET created_at = now() - interval '61 minutes'
   WHERE user_id = pg_temp.uid('a') AND payload ->> 'nickname' = 'notice_c';
  PERFORM pg_temp.sign_up('e');
  PERFORM pg_temp.expect('an hour later', pg_temp.claim(), 'new_player notice_e');
  UPDATE public.user_events SET read_at = now() WHERE user_id = pg_temp.uid('a');
  PERFORM pg_temp.sign_up('f');
  UPDATE public.user_events SET read_at = now() WHERE user_id = pg_temp.uid('a');
  PERFORM pg_temp.expect('seen meanwhile', pg_temp.claim(), NULL);

  -- Nothing stays of a deleted account.
  DELETE FROM auth.users WHERE id = pg_temp.uid('d');
  PERFORM pg_temp.expect('deleted', pg_temp.told(), 'a:c, a:e, a:f');

  UPDATE public.app_settings SET value = 0 WHERE key = 'new_player_notice_enabled';
  PERFORM pg_temp.sign_up('1');
  PERFORM pg_temp.expect('switched off', pg_temp.told(), 'a:c, a:e, a:f');

  -- A failure must not stop the registration.
  UPDATE public.app_settings SET value = 1 WHERE key = 'new_player_notice_enabled';
  ALTER TABLE public.user_events ADD CONSTRAINT notice_fails CHECK (type <> 'new_player') NOT VALID;
  PERFORM pg_temp.sign_up('2');
  PERFORM pg_temp.expect('registered', (SELECT count(*)::text FROM public.profiles WHERE id = pg_temp.uid('2')), '1');
END $$;

ROLLBACK;

\echo 'new player notice checks: PASS'
