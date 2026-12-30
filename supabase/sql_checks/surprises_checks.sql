\echo 'surprises checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('f4000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'surprise_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b']) AS key;

CREATE FUNCTION pg_temp.expect(p_what text, p_key text, p_code text, p_expected integer) RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_times integer;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', 'f4000000-0000-0000-0000-00000000000' || p_key, true);
  SET LOCAL ROLE authenticated;
  v_times := public.find_surprise(p_code);
  RESET ROLE;
  IF v_times IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: got %', p_what, v_times;
  END IF;
END $$;

DO $$
BEGIN
  IF has_table_privilege('authenticated', 'public.surprises_found', 'SELECT, INSERT, UPDATE, DELETE')
     OR has_table_privilege('anon', 'public.surprises_found', 'SELECT, INSERT, UPDATE, DELETE') THEN
    RAISE EXCEPTION 'a client can access surprises_found';
  END IF;
  IF has_function_privilege('anon', 'public.find_surprise(text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'a guest can find surprises';
  END IF;

  UPDATE public.app_settings SET value = 0 WHERE key = 'surprises_enabled';
  PERFORM pg_temp.expect('switched off', 'a', 'ducks', 0);

  UPDATE public.app_settings SET value = 1 WHERE key = 'surprises_enabled';
  PERFORM pg_temp.expect('first time, not used up meanwhile', 'a', 'ducks', 1);
  PERFORM pg_temp.expect('second time', 'a', 'ducks', 2);
  PERFORM pg_temp.expect('another surprise', 'a', 'robot', 1);
  PERFORM pg_temp.expect('another player', 'b', 'ducks', 1);
  PERFORM pg_temp.expect('unknown to the server', 'a', 'from_a_newer_app', 0);
  PERFORM pg_temp.expect('nothing named', 'a', NULL, 0);
END;
$$;

ROLLBACK;

\echo 'surprises checks: PASS'
