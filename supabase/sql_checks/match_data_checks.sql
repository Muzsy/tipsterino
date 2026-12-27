\echo 'match data checks starting...'

-- Details, league tables and crests are downloaded only while switched on, only
-- when due, and clients read them only through functions. Rolled back at the end.

BEGIN;

SET LOCAL search_path TO pg_catalog, public;

-- ---------------------------------------------------------------------------
-- Privileges and starting state
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_name text;
  v_role text;
BEGIN
  IF public.app_setting('match_data_enabled') <> 0
     OR public.app_setting('club_crests_enabled') <> 0 THEN
    RAISE EXCEPTION 'settings: match data must start switched off';
  END IF;

  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    FOREACH v_name IN ARRAY ARRAY['clubs', 'fixture_details', 'league_tables'] LOOP
      IF has_table_privilege(v_role, format('public.%I', v_name),
                             'SELECT, INSERT, UPDATE, DELETE, TRUNCATE') THEN
        RAISE EXCEPTION 'privileges: % can access public.%', v_role, v_name;
      END IF;
    END LOOP;
    FOREACH v_name IN ARRAY ARRAY[
      'claim_details_due()', 'claim_tables_due()', 'claim_crests_due()',
      'fixtures_due_for_details()', 'leagues_due_for_table()',
      'clubs_due_for_crest()', 'trigger_match_data_sync()'
    ] LOOP
      IF has_function_privilege(v_role, 'public.' || v_name, 'EXECUTE') THEN
        RAISE EXCEPTION 'privileges: % can run %', v_role, v_name;
      END IF;
    END LOOP;
    FOREACH v_name IN ARRAY ARRAY[
      'get_league_table(integer)', 'list_club_crests()', 'club_crest(integer, bigint)'
    ] LOOP
      IF NOT has_function_privilege(v_role, 'public.' || v_name, 'EXECUTE') THEN
        RAISE EXCEPTION 'privileges: % cannot run %', v_role, v_name;
      END IF;
    END LOOP;
  END LOOP;

  IF NOT EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'sync-match-data' AND active) THEN
    RAISE EXCEPTION 'schedule: the sync-match-data job is missing';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- What is due
-- ---------------------------------------------------------------------------
UPDATE public.leagues SET is_enabled = false;
INSERT INTO public.leagues (id, name, is_enabled) VALUES
  (-1, 'Enabled test league', true),
  (-2, 'Disabled test league', false),
  (-3, 'League without matches', true);

INSERT INTO public.fixtures
  (id, league_id, season, kickoff_at, status, home_team, away_team, details_requested_at)
VALUES
  (-1, -1, 2026, now() + interval '30 minutes', 'NS', 'Lineup soon', 'B', NULL),
  (-2, -1, 2026, now() + interval '30 minutes', 'NS', 'Lineup known', 'B', NULL),
  (-3, -1, 2026, now() + interval '2 hours', 'NS', 'Too early', 'B', NULL),
  (-4, -1, 2026, now() - interval '1 hour', '1H', 'Being played', 'B', NULL),
  (-5, -1, 2026, now() - interval '2 hours', 'NS', 'Just over', 'B', NULL),
  (-6, -1, 2026, now() - interval '2 hours', 'NS', 'Just asked', 'B', now() - interval '5 minutes'),
  (-7, -1, 2026, now() - interval '3 hours', 'FT', 'Has everything', 'B', now() - interval '1 hour'),
  (-8, -1, 2026, now() - interval '7 hours', 'FT', 'To be corrected', 'B', now() - interval '5 hours'),
  (-9, -1, 2026, now() - interval '7 hours', 'FT', 'Corrected', 'B', now() - interval '30 minutes'),
  (-10, -1, 2026, now() - interval '4 days', 'NS', 'Given up', 'B', NULL),
  (-11, -1, 2026, now() - interval '3 hours', 'PST', 'Postponed', 'B', NULL),
  (-12, -2, 2026, now() - interval '3 hours', 'FT', 'Disabled league', 'B', NULL),
  -- The result is known from the ticket settlement, the details are not.
  (-13, -1, 2025, now() - interval '3 hours', 'FT', 'Only the result', 'B', NULL);

INSERT INTO public.fixture_details (fixture_id, status, lineups, synced_at) VALUES
  (-2, 'NS', '{}', now()), (-7, 'FT', '{}', now()),
  (-8, 'FT', '{}', now()), (-9, 'FT', '{}', now());

INSERT INTO public.clubs (id, name, crest, crest_synced_at, crest_requested_at) VALUES
  (-1, 'With crest', '\x89504e47', to_timestamp(1000), now()),
  (-2, 'Never asked', NULL, NULL, NULL),
  (-3, 'Failed yesterday', NULL, NULL, now() - interval '1 day'),
  (-4, 'Failed long ago', NULL, NULL, now() - interval '8 days'),
  (-5, 'Same name', '\x89504e47', now(), now()),
  (-6, 'Same name', NULL, NULL, now());

INSERT INTO public.league_tables (league_id, season, standings, synced_at) VALUES
  (-1, 2026, '[{"rank": 1}]', now()), (-2, 2026, '[]', now());

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM public.fixtures_due_for_details())
     OR EXISTS (SELECT 1 FROM public.leagues_due_for_table())
     OR EXISTS (SELECT 1 FROM public.clubs_due_for_crest()) THEN
    RAISE EXCEPTION 'switch: something is downloaded while switched off';
  END IF;

  SET LOCAL ROLE anon;
  IF public.get_league_table(-1) IS NOT NULL
     OR EXISTS (SELECT 1 FROM public.list_club_crests()) THEN
    RAISE EXCEPTION 'switch: something is shown while switched off';
  END IF;
  BEGIN
    PERFORM public.club_crest(-1);
    RAISE EXCEPTION 'switch: a crest is served while switched off';
  EXCEPTION WHEN sqlstate 'PT404' THEN NULL;
  END;
  RESET ROLE;
END;
$$;

UPDATE public.app_settings SET value = 1
 WHERE key IN ('match_data_enabled', 'club_crests_enabled');

DO $$
DECLARE
  v_ids bigint[];
  v_row record;
BEGIN
  SET LOCAL ROLE service_role;
  SELECT array_agg(id ORDER BY id DESC) INTO v_ids
    FROM public.claim_details_due() AS id WHERE id < 0;
  IF v_ids IS DISTINCT FROM ARRAY[-1, -5, -8, -13]::bigint[] THEN
    RAISE EXCEPTION 'details: unexpected matches are due: %', v_ids;
  END IF;
  IF EXISTS (SELECT 1 FROM public.claim_details_due() AS id WHERE id < 0) THEN
    RAISE EXCEPTION 'details: a match is asked for twice in a row';
  END IF;

  SELECT * INTO v_row FROM public.claim_tables_due();
  IF v_row IS DISTINCT FROM ROW(-1, 2026) THEN
    RAISE EXCEPTION 'tables: unexpected league is due: %', v_row;
  END IF;
  IF EXISTS (SELECT 1 FROM public.claim_tables_due()) THEN
    RAISE EXCEPTION 'tables: a league is asked for twice in a row';
  END IF;

  SELECT array_agg(id ORDER BY id DESC) INTO v_ids
    FROM public.claim_crests_due() AS id WHERE id < 0;
  IF v_ids IS DISTINCT FROM ARRAY[-2, -4]::bigint[] THEN
    RAISE EXCEPTION 'crests: unexpected clubs are due: %', v_ids;
  END IF;
  RESET ROLE;

  -- Two hours later: only if a match has ended since.
  UPDATE public.leagues SET table_requested_at = now() - interval '2 hours' WHERE id = -1;
  IF NOT EXISTS (SELECT 1 FROM public.leagues_due_for_table()) THEN
    RAISE EXCEPTION 'tables: not refreshed after a match';
  END IF;
  DELETE FROM public.fixtures WHERE id IN (-5, -6, -7, -11, -13);
  IF EXISTS (SELECT 1 FROM public.leagues_due_for_table()) THEN
    RAISE EXCEPTION 'tables: refreshed although no match ended';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Reading as a guest
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_table jsonb;
  v_rows text;
BEGIN
  SET LOCAL ROLE anon;

  v_table := public.get_league_table(-1);
  IF v_table ->> 'league_name' IS DISTINCT FROM 'Enabled test league'
     OR v_table #>> '{standings,0,rank}' IS DISTINCT FROM '1' THEN
    RAISE EXCEPTION 'table: unexpected answer %', v_table;
  END IF;
  IF public.get_league_table(-2) IS NOT NULL OR public.get_league_table(-3) IS NOT NULL THEN
    RAISE EXCEPTION 'table: a disabled or empty league has a table';
  END IF;

  SELECT string_agg(format('%s/%s/%s', club_id, name, version), ', ') INTO v_rows
    FROM public.list_club_crests() WHERE club_id < 0;
  IF v_rows IS DISTINCT FROM '-1/With crest/1000' THEN
    RAISE EXCEPTION 'crests: unexpected list %', v_rows;
  END IF;
  IF public.club_crest(-1) IS DISTINCT FROM '\x89504e47'::bytea THEN
    RAISE EXCEPTION 'crests: wrong image';
  END IF;

  RESET ROLE;
END;
$$;

ROLLBACK;

\echo 'match data checks: PASS'
