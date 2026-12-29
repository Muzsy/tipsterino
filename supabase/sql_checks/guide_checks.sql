\echo 'guide checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('f2000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'guide_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b']) AS key;

CREATE FUNCTION pg_temp.due(p_key text) RETURNS boolean LANGUAGE plpgsql AS $$
DECLARE v_due boolean;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', 'f2000000-0000-0000-0000-00000000000' || p_key, true);
  SET LOCAL ROLE authenticated;
  v_due := public.is_guide_due();
  RESET ROLE;
  RETURN v_due;
END $$;

DO $$
DECLARE v_role text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    IF has_table_privilege(v_role, 'public.guide_seen', 'SELECT, INSERT, UPDATE, DELETE') THEN
      RAISE EXCEPTION '% can access guide_seen', v_role;
    END IF;
  END LOOP;
  IF has_function_privilege('anon', 'public.is_guide_due()', 'EXECUTE')
     OR has_function_privilege('anon', 'public.mark_guide_seen()', 'EXECUTE') THEN
    RAISE EXCEPTION 'a guest can call the guide';
  END IF;

  -- "a" registers after the switch, "b" played before it.
  UPDATE public.profiles SET created_at = now() + interval '1 minute'
   WHERE id = 'f2000000-0000-0000-0000-00000000000a';
  UPDATE public.profiles SET created_at = now() - interval '1 minute'
   WHERE id = 'f2000000-0000-0000-0000-00000000000b';

  UPDATE public.app_settings SET value = 0 WHERE key = 'guide_enabled';
  IF pg_temp.due('a') THEN
    RAISE EXCEPTION 'due while switched off';
  END IF;

  UPDATE public.app_settings SET value = 1 WHERE key = 'guide_enabled';
  IF NOT pg_temp.due('a') THEN
    RAISE EXCEPTION 'not due for a new player';
  END IF;
  IF pg_temp.due('b') THEN
    RAISE EXCEPTION 'due for an old player';
  END IF;

  PERFORM set_config('request.jwt.claim.sub', 'f2000000-0000-0000-0000-00000000000a', true);
  SET LOCAL ROLE authenticated;
  PERFORM public.mark_guide_seen(), public.mark_guide_seen();
  RESET ROLE;
  IF pg_temp.due('a') THEN
    RAISE EXCEPTION 'due again after it was seen';
  END IF;
END;
$$;

ROLLBACK;

\echo 'guide checks: PASS'
