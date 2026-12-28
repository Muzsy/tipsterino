\echo 'display on account checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('d1500000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'display_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b']) AS key;

DO $$
DECLARE
  v_a uuid := 'd1500000-0000-0000-0000-00000000000a';
  v_b uuid := 'd1500000-0000-0000-0000-00000000000b';
  v_count integer;
  v_wrong text;
BEGIN
  IF EXISTS (SELECT 1 FROM public.profiles WHERE id IN (v_a, v_b)
                AND (display_look IS NOT NULL OR display_locale IS NOT NULL)) THEN
    RAISE EXCEPTION 'a new account must not have a look or a language yet';
  END IF;

  PERFORM set_config('request.jwt.claim.sub', v_a::text, true);
  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_a, 'role', 'authenticated')::text, true);
  SET LOCAL ROLE authenticated;

  UPDATE public.profiles SET display_look = 'stands', display_locale = 'system' WHERE id = v_a;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  IF v_count <> 1 THEN RAISE EXCEPTION 'the own look was not saved'; END IF;

  UPDATE public.profiles SET display_look = 'stands' WHERE id = v_b;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  IF v_count <> 0 THEN RAISE EXCEPTION 'the look of another user was changed'; END IF;

  FOREACH v_wrong IN ARRAY ARRAY['', 'hungarian', 'HU', '<b>'] LOOP
    BEGIN
      UPDATE public.profiles SET display_locale = v_wrong WHERE id = v_a;
      RAISE EXCEPTION 'language % was accepted', v_wrong;
    EXCEPTION WHEN check_violation THEN NULL;
    END;
  END LOOP;
  BEGIN
    UPDATE public.profiles SET display_look = repeat('a', 41) WHERE id = v_a;
    RAISE EXCEPTION 'a look that is too long was accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  RESET ROLE;

  IF has_column_privilege('anon', 'public.profiles', 'display_look', 'SELECT')
     OR has_column_privilege('anon', 'public.profiles', 'display_look', 'UPDATE') THEN
    RAISE EXCEPTION 'a guest reaches the look of the users';
  END IF;
END $$;

ROLLBACK;

\echo 'display on account checks passed'
