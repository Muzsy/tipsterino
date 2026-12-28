\echo 'reserve leagues checks starting...'

-- Everything is rolled back at the end.
BEGIN;

SET LOCAL search_path TO pg_catalog, public;

INSERT INTO auth.users (id, raw_user_meta_data)
VALUES ('1ea70000-0000-0000-0000-00000000000a',
        '{"nickname": "reserve_test_a", "avatar_key": "default", "consents": ["adult","terms","privacy"]}');
INSERT INTO public.staff (user_id, role) VALUES ('1ea70000-0000-0000-0000-00000000000a', 'admin');

DO $$
BEGIN
  IF public.app_setting('fill_days_below') <> 0 THEN
    RAISE EXCEPTION 'a new feature has to start switched off';
  END IF;
  IF EXISTS (SELECT 1 FROM public.days_to_fill()) THEN
    RAISE EXCEPTION 'a day is to be filled while switched off';
  END IF;
END $$;

UPDATE public.leagues SET is_enabled = false, is_reserve = false;
UPDATE public.app_settings SET value = 2 WHERE key = 'fill_days_below';
INSERT INTO public.leagues (id, name, sort_order, is_enabled, is_reserve) VALUES
  (-1, 'Ordinary', 1, true, false), (-2, 'Reserve', 2, true, true),
  (-3, 'Empty reserve', 3, true, true), (-4, 'Switched off', 4, false, false);

-- 23:30 on 1 March in Budapest, where the day began at 23:00 UTC.
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team) VALUES
  (-1, -1, 2030, '2030-02-28 23:30Z', 'FT', 'A', 'B'),
  (-2, -2, 2030, '2030-03-01 20:00Z', 'NS', 'C', 'D'),
  (-3, -1, 2030, '2030-03-02 12:00Z', 'NS', 'E', 'F'),
  (-4, -1, 2030, '2030-03-02 13:00Z', 'PST', 'G', 'H'),
  (-5, -1, 2030, '2030-03-02 14:00Z', 'NS', 'No', 'Odds'),
  (-6, -4, 2030, '2030-03-02 15:00Z', 'NS', 'Off', 'League');
INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at)
SELECT id, 7, 2, 3, 4, now() FROM unnest(ARRAY[-1, -2, -3, -4, -6]) AS id;

DO $$
DECLARE
  v_days text;
  v_role text;
  v_ids integer[];
  v_now timestamptz := '2030-03-01 22:30Z';
BEGIN
  SELECT string_agg(to_char(starts_at AT TIME ZONE 'UTC', 'DD HH24') || ':' || missing, ', ' ORDER BY starts_at)
    INTO v_days FROM public.days_to_fill(v_now);
  -- The first day is full with a match that is over and a reserve one.
  IF v_days IS DISTINCT FROM '01 23:1, 02 23:2' THEN
    RAISE EXCEPTION 'unexpected days: %', v_days;
  END IF;
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    IF has_function_privilege(v_role, 'public.days_to_fill(timestamptz)', 'EXECUTE')
       OR has_function_privilege('anon', 'public.staff_set_league_state(integer, text)', 'EXECUTE') THEN
      RAISE EXCEPTION 'privileges: % reaches the server functions', v_role;
    END IF;
  END LOOP;

  UPDATE public.fixtures SET kickoff_at = now() + interval '1 day' WHERE id = -2;
  SELECT array_agg(league_id) INTO v_ids FROM public.list_leagues();
  IF v_ids IS DISTINCT FROM ARRAY[-1, -2] THEN
    RAISE EXCEPTION 'list: unexpected leagues %', v_ids;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.list_upcoming_fixtures() WHERE fixture_id = -2) THEN
    RAISE EXCEPTION 'a stored match of a reserve league is not offered';
  END IF;
END $$;

-- The weekly games take reserve matches only for the places left empty.
DO $$
DECLARE
  -- Thursday.
  v_now timestamptz := '2030-03-07 12:00Z';
  v_ids bigint[];
BEGIN
  INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team) VALUES
    (-11, -1, 2030, '2030-03-09 12:00Z', 'NS', 'A', 'B'),
    (-12, -1, 2030, '2030-03-09 13:00Z', 'NS', 'C', 'D'),
    (-13, -2, 2030, '2030-03-09 14:00Z', 'NS', 'E', 'F');
  INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at, synced_at)
  SELECT id, 7, 2, 3, 4, v_now, v_now FROM unnest(ARRAY[-11, -12, -13]) AS id;
  v_ids := public.week_fixtures(v_now, 2, 2);
  IF NOT (v_ids @> ARRAY[-11, -12]::bigint[]) THEN
    RAISE EXCEPTION 'a reserve match took the place of another: %', v_ids;
  END IF;
  IF NOT (public.week_fixtures(v_now, 3, 3) @> ARRAY[-13]::bigint[]) THEN
    RAISE EXCEPTION 'the reserve match did not fill the empty place';
  END IF;
END $$;

DO $$
DECLARE
  v_state text;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', '1ea70000-0000-0000-0000-00000000000a', true);
  PERFORM set_config('request.jwt.claims',
    '{"sub": "1ea70000-0000-0000-0000-00000000000a", "role": "authenticated"}', true);
  SET LOCAL ROLE authenticated;
  FOREACH v_state IN ARRAY ARRAY['reserve', 'reserve', 'on', 'off'] LOOP
    PERFORM public.staff_set_league_state(-4, v_state);
  END LOOP;
  IF (SELECT string_agg(c ->> 'new_value', ' ') FROM public.staff_list_setting_changes() c
       WHERE c ->> 'key' = 'Switched off') IS DISTINCT FROM 'off on reserve' THEN
    RAISE EXCEPTION 'admin: the changes are not listed once each';
  END IF;
  BEGIN
    PERFORM public.staff_set_league_state(-4, 'maybe');
    RAISE EXCEPTION 'an unknown state was accepted' USING ERRCODE = 'assert_failure';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  -- As the earlier version of the app does it.
  PERFORM public.staff_set_league(-2, true);
  RESET ROLE;
  IF (SELECT is_reserve OR NOT is_enabled FROM public.leagues WHERE id = -2) THEN
    RAISE EXCEPTION 'admin: the league was not switched on';
  END IF;
END $$;

ROLLBACK;

\echo 'reserve leagues checks: PASS'
