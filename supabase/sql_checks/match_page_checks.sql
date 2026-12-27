\echo 'match page checks starting...'

-- Absences are asked for only when due, and the page of a match is one answer that
-- guests can read. Rolled back at the end.

BEGIN;

SET LOCAL search_path TO pg_catalog, public;

DO $$
DECLARE
  v_role text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    IF has_table_privilege(v_role, 'public.fixture_absences',
                           'SELECT, INSERT, UPDATE, DELETE, TRUNCATE')
       OR has_function_privilege(v_role, 'public.fixtures_due_for_absences()', 'EXECUTE')
       OR has_function_privilege(v_role, 'public.claim_absences_due()', 'EXECUTE') THEN
      RAISE EXCEPTION 'privileges: % has too much', v_role;
    END IF;
    IF NOT has_function_privilege(v_role, 'public.get_match(bigint)', 'EXECUTE') THEN
      RAISE EXCEPTION 'privileges: % cannot read a match', v_role;
    END IF;
  END LOOP;
END;
$$;

UPDATE public.leagues SET is_enabled = false;
INSERT INTO public.leagues (id, name, is_enabled) VALUES
  (-1, 'Enabled test league', true),
  (-2, 'Disabled test league', false);

INSERT INTO public.fixtures
  (id, league_id, season, kickoff_at, status, home_team, away_team,
   home_club_id, away_club_id, absences_requested_at)
VALUES
  (-1, -1, 2026, now() + interval '1 day', 'NS', 'A', 'B', -10, -11, NULL),
  (-2, -1, 2026, now() + interval '1 day', 'NS', 'C', 'D', NULL, NULL, now() - interval '5 hours'),
  (-3, -1, 2026, now() + interval '1 day', 'NS', 'Just asked', 'B', NULL, NULL, now() - interval '1 hour'),
  (-4, -1, 2026, now() + interval '3 days', 'NS', 'Too early', 'B', NULL, NULL, NULL),
  (-5, -1, 2026, now() - interval '1 hour', 'NS', 'Started', 'B', NULL, NULL, NULL),
  (-6, -1, 2026, now() + interval '1 day', 'PST', 'Postponed', 'B', NULL, NULL, NULL),
  (-7, -2, 2026, now() + interval '1 day', 'NS', 'Disabled', 'B', NULL, NULL, NULL);

INSERT INTO public.league_tables (league_id, season, standings, synced_at) VALUES
  (-1, 2026, '[{"club_id": -11, "rank": 1}, {"club_id": -10, "rank": 2}]', now());
INSERT INTO public.fixture_absences (fixture_id, players, synced_at) VALUES
  (-1, '[{"player": "X"}]', now());
INSERT INTO public.fixture_details (fixture_id, status, venue, synced_at) VALUES
  (-1, 'NS', 'Stadium', now());

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM public.fixtures_due_for_absences())
     OR public.get_match(-1) IS NOT NULL THEN
    RAISE EXCEPTION 'switch: something works while switched off';
  END IF;
END;
$$;

UPDATE public.app_settings SET value = 1 WHERE key = 'match_data_enabled';

DO $$
DECLARE
  v_ids bigint[];
  v_match jsonb;
BEGIN
  SET LOCAL ROLE service_role;
  SELECT array_agg(id ORDER BY id DESC) INTO v_ids
    FROM public.claim_absences_due() AS id WHERE id < 0;
  IF v_ids IS DISTINCT FROM ARRAY[-1, -2]::bigint[] THEN
    RAISE EXCEPTION 'absences: unexpected matches are due: %', v_ids;
  END IF;
  IF EXISTS (SELECT 1 FROM public.claim_absences_due() AS id WHERE id < 0) THEN
    RAISE EXCEPTION 'absences: a match is asked for twice in a row';
  END IF;
  RESET ROLE;

  SET LOCAL ROLE anon;
  v_match := public.get_match(-1);
  IF v_match #>> '{home_place,rank}' IS DISTINCT FROM '2'
     OR v_match #>> '{away_place,rank}' IS DISTINCT FROM '1'
     OR v_match #>> '{absences,0,player}' IS DISTINCT FROM 'X'
     OR v_match #>> '{details,venue}' IS DISTINCT FROM 'Stadium' THEN
    RAISE EXCEPTION 'match: unexpected answer %', v_match;
  END IF;

  v_match := public.get_match(-2);
  IF v_match ->> 'home_team' IS DISTINCT FROM 'C'
     OR v_match ->> 'home_place' IS NOT NULL
     OR v_match ->> 'absences' IS NOT NULL
     OR v_match ->> 'details' IS NOT NULL THEN
    RAISE EXCEPTION 'match: unknown parts must be null: %', v_match;
  END IF;
  IF public.get_match(-7) IS NOT NULL OR public.get_match(-99) IS NOT NULL THEN
    RAISE EXCEPTION 'match: a disabled or missing match is shown';
  END IF;
  RESET ROLE;
END;
$$;

ROLLBACK;

\echo 'match page checks: PASS'
