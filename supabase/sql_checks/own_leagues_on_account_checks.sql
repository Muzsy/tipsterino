\echo 'own leagues on account checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('d1600000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'leagues_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b']) AS key;

DO $$
DECLARE
  v_a uuid := 'd1600000-0000-0000-0000-00000000000a';
  v_b uuid := 'd1600000-0000-0000-0000-00000000000b';
  v_count integer;
  v_wrong text;
BEGIN
  IF EXISTS (SELECT 1 FROM public.profiles
              WHERE id IN (v_a, v_b) AND own_leagues IS NOT NULL) THEN
    RAISE EXCEPTION 'a new account must not have own leagues yet';
  END IF;

  PERFORM set_config('request.jwt.claim.sub', v_a::text, true);
  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_a, 'role', 'authenticated')::text, true);
  SET LOCAL ROLE authenticated;

  UPDATE public.profiles SET own_leagues = '{39,140}' WHERE id = v_a;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  IF v_count <> 1 THEN RAISE EXCEPTION 'the own leagues were not saved'; END IF;
  -- Every star taken off is a choice too.
  UPDATE public.profiles SET own_leagues = '{}' WHERE id = v_a;
  IF (SELECT own_leagues FROM public.profiles WHERE id = v_a) IS DISTINCT FROM '{}'::integer[] THEN
    RAISE EXCEPTION 'an empty choice was not kept';
  END IF;

  UPDATE public.profiles SET own_leagues = '{39}' WHERE id = v_b;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  IF v_count <> 0 THEN RAISE EXCEPTION 'the leagues of another user were changed'; END IF;

  FOREACH v_wrong IN ARRAY ARRAY['{39,NULL}', '{{39},{140}}', '{' || repeat('1,', 200) || '1}'] LOOP
    BEGIN
      UPDATE public.profiles SET own_leagues = v_wrong::integer[] WHERE id = v_a;
      RAISE EXCEPTION 'own leagues % were accepted', left(v_wrong, 20);
    EXCEPTION WHEN check_violation THEN NULL;
    END;
  END LOOP;
  RESET ROLE;

  IF has_column_privilege('anon', 'public.profiles', 'own_leagues', 'SELECT')
     OR has_column_privilege('anon', 'public.profiles', 'own_leagues', 'UPDATE') THEN
    RAISE EXCEPTION 'a guest reaches the own leagues of the users';
  END IF;
END $$;

ROLLBACK;

\echo 'own leagues on account checks passed'
