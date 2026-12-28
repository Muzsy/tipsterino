\echo 'leagues checks starting...'

-- Everything is rolled back at the end.
BEGIN;

SET LOCAL search_path TO pg_catalog, public;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('1ea60000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'league_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b']) AS key;
INSERT INTO public.staff (user_id, role) VALUES
  ('1ea60000-0000-0000-0000-00000000000a', 'admin'),
  ('1ea60000-0000-0000-0000-00000000000b', 'moderator');

UPDATE public.leagues SET is_enabled = false;
INSERT INTO public.leagues (id, name, country_code, sort_order, is_enabled, is_featured, odds_synced_at) VALUES
  (-1, 'Never asked', 'HU', 1, true, true, NULL),
  (-2, 'Asked long ago', 'GB-ENG', 2, true, false,
   now() - make_interval(mins => public.app_setting('odds_refresh_minutes'))),
  (-3, 'Asked just now', 'EU', 3, true, false, now() - interval '5 minutes'),
  (-4, 'Disabled', 'SE', 4, false, false, NULL);
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team) VALUES
  (-1, -1, 2026, now() + interval '1 day', 'NS', 'A', 'B'),
  (-2, -1, 2026, now() + interval '2 days', 'NS', 'C', 'D'),
  (-3, -1, 2026, now() + interval '8 days', 'NS', 'E', 'F');
INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at)
VALUES (-1, 7, 2, 3, 4, now());

DO $$
DECLARE
  v_ids integer[];
  v_role text;
  v_league jsonb;
BEGIN
  SELECT array_agg(d ORDER BY d) INTO v_ids FROM public.leagues_due_for_odds() d;
  IF v_ids IS DISTINCT FROM ARRAY[-2, -1] THEN
    RAISE EXCEPTION 'odds: unexpected leagues are due: %', v_ids;
  END IF;
  IF NOT has_function_privilege('service_role', 'public.leagues_due_for_odds()', 'EXECUTE') THEN
    RAISE EXCEPTION 'privileges: the download cannot ask what is due';
  END IF;
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    IF has_function_privilege(v_role, 'public.leagues_due_for_odds()', 'EXECUTE') THEN
      RAISE EXCEPTION 'privileges: % can ask what is due', v_role;
    END IF;
  END LOOP;

  SET LOCAL ROLE anon;
  SELECT array_agg(league_id) INTO v_ids FROM public.list_leagues();
  RESET ROLE;
  IF v_ids IS DISTINCT FROM ARRAY[-1, -2, -3] THEN
    RAISE EXCEPTION 'list: unexpected leagues %', v_ids;
  END IF;

  -- A moderator is not enough.
  PERFORM set_config('request.jwt.claim.sub', '1ea60000-0000-0000-0000-00000000000b', true);
  PERFORM set_config('request.jwt.claims',
    '{"sub": "1ea60000-0000-0000-0000-00000000000b", "role": "authenticated"}', true);
  SET LOCAL ROLE authenticated;
  BEGIN
    PERFORM public.staff_set_league(-4, true);
    RAISE EXCEPTION 'a moderator switched a league on' USING ERRCODE = 'assert_failure';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    PERFORM public.staff_list_leagues();
    RAISE EXCEPTION 'a moderator listed the leagues' USING ERRCODE = 'assert_failure';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  PERFORM set_config('request.jwt.claim.sub', '1ea60000-0000-0000-0000-00000000000a', true);
  PERFORM set_config('request.jwt.claims',
    '{"sub": "1ea60000-0000-0000-0000-00000000000a", "role": "authenticated"}', true);
  SELECT l INTO v_league FROM public.staff_list_leagues() l WHERE l ->> 'id' = '-1';
  IF NOT v_league @> '{"is_enabled": true, "matches": 2, "with_odds": 1, "country_code": "HU"}' THEN
    RAISE EXCEPTION 'admin: unexpected league %', v_league;
  END IF;
  PERFORM public.staff_set_league(-3, false);
  PERFORM public.staff_set_league(-3, false);
  PERFORM public.staff_set_league(-3, true);
  IF (SELECT count(*) FROM public.staff_list_setting_changes() c
       WHERE c ->> 'key' = 'Asked just now' AND c ->> 'changed_by' = 'league_test_a') <> 2 THEN
    RAISE EXCEPTION 'admin: the changes are not listed once each';
  END IF;
  BEGIN
    PERFORM public.staff_set_league(-99, true);
    RAISE EXCEPTION 'an unknown league was accepted' USING ERRCODE = 'assert_failure';
  EXCEPTION WHEN no_data_found THEN NULL;
  END;
  RESET ROLE;
  IF NOT EXISTS (SELECT 1 FROM public.leagues_due_for_odds() d WHERE d = -3) THEN
    RAISE EXCEPTION 'odds: a league that was switched on is not due at once';
  END IF;
END;
$$;

ROLLBACK;

\echo 'leagues checks: PASS'
