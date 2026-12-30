\echo 'beta perk notice checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('f3000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'perk_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b']) AS key;

CREATE FUNCTION pg_temp.expect(p_what text, p_key text, p_expected boolean) RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_taken boolean;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', 'f3000000-0000-0000-0000-00000000000' || p_key, true);
  SET LOCAL ROLE authenticated;
  v_taken := public.take_beta_perk_notice();
  RESET ROLE;
  IF v_taken IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: got %', p_what, v_taken;
  END IF;
END $$;

DO $$
BEGIN
  IF has_table_privilege('authenticated', 'public.beta_perk_notice_seen', 'SELECT, INSERT, UPDATE, DELETE')
     OR has_table_privilege('anon', 'public.beta_perk_notice_seen', 'SELECT, INSERT, UPDATE, DELETE') THEN
    RAISE EXCEPTION 'a client can access beta_perk_notice_seen';
  END IF;
  IF has_function_privilege('anon', 'public.take_beta_perk_notice()', 'EXECUTE') THEN
    RAISE EXCEPTION 'a guest can take the notice';
  END IF;

  UPDATE public.app_settings SET value = 0 WHERE key IN ('beta_perk_notice_enabled', 'membership_enabled');
  PERFORM pg_temp.expect('switched off', 'a', false);

  UPDATE public.app_settings SET value = 1 WHERE key = 'beta_perk_notice_enabled';
  PERFORM pg_temp.expect('first time', 'a', true);
  PERFORM pg_temp.expect('second time', 'a', false);

  UPDATE public.app_settings SET value = 1 WHERE key = 'membership_enabled';
  PERFORM pg_temp.expect('membership on sale', 'b', false);
  UPDATE public.app_settings SET value = 0 WHERE key = 'membership_enabled';
  PERFORM pg_temp.expect('not used up meanwhile', 'b', true);
END;
$$;

ROLLBACK;

\echo 'beta perk notice checks: PASS'
