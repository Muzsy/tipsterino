\echo 'fixtures + odds checks starting...'

-- Clients may only read the match list; the list hides and dates matches by the
-- server settings. Everything is rolled back at the end.

BEGIN;

SET LOCAL search_path TO pg_catalog, public;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_table text;
  v_role text;
BEGIN
  FOREACH v_table IN ARRAY ARRAY['leagues', 'fixtures', 'odds'] LOOP
    IF NOT (SELECT relrowsecurity FROM pg_class
             WHERE oid = format('public.%I', v_table)::regclass) THEN
      RAISE EXCEPTION 'privileges: RLS is off on public.%', v_table;
    END IF;

    FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
      IF has_table_privilege(v_role, format('public.%I', v_table),
                             'SELECT, INSERT, UPDATE, DELETE, TRUNCATE') THEN
        RAISE EXCEPTION 'privileges: % can access public.%', v_role, v_table;
      END IF;
    END LOOP;

    IF NOT has_table_privilege('service_role', format('public.%I', v_table), 'INSERT')
       OR NOT has_table_privilege('service_role', format('public.%I', v_table), 'UPDATE') THEN
      RAISE EXCEPTION 'privileges: service_role cannot write public.%', v_table;
    END IF;
  END LOOP;

  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    IF NOT has_function_privilege(v_role, 'public.list_upcoming_fixtures()', 'EXECUTE') THEN
      RAISE EXCEPTION 'privileges: % cannot read the match list', v_role;
    END IF;
    IF has_function_privilege(v_role, 'public.trigger_fixtures_sync()', 'EXECUTE') THEN
      RAISE EXCEPTION 'privileges: % can start a sync', v_role;
    END IF;
  END LOOP;

  IF NOT EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'sync-fixtures' AND active) THEN
    RAISE EXCEPTION 'schedule: the sync-fixtures job is missing';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Match list
-- ---------------------------------------------------------------------------
INSERT INTO public.leagues (id, name, is_enabled) VALUES
  (-1, 'Enabled test league', true),
  (-2, 'Disabled test league', false);

INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team) VALUES
  (-1, -1, 2026, now() + interval '1 day', 'NS', 'With odds', 'B'),
  (-2, -1, 2026, now() + interval '2 days', 'NS', 'Without odds', 'B'),
  (-3, -1, 2026, now() - interval '1 minute', 'NS', 'Started', 'B'),
  (-4, -1, 2026, now() + interval '8 days', 'NS', 'Too far', 'B'),
  (-5, -1, 2026, now() + interval '1 day', 'PST', 'Postponed', 'B'),
  (-6, -2, 2026, now() + interval '1 day', 'NS', 'Disabled league', 'B');

-- The source changed the odds long ago and confirmed them an hour ago.
INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at, synced_at)
VALUES (-1, 7, 1.85, 3.40, 4.20, now() - interval '6 days', now() - interval '1 hour');

DO $$
DECLARE
  v_ids bigint[];
  v_row record;
BEGIN
  SET LOCAL ROLE anon;

  SELECT array_agg(fixture_id ORDER BY fixture_id DESC) INTO v_ids
    FROM public.list_upcoming_fixtures() WHERE fixture_id < 0;
  IF v_ids IS DISTINCT FROM ARRAY[-1, -2]::bigint[] THEN
    RAISE EXCEPTION 'list: unexpected matches %', v_ids;
  END IF;

  SELECT * INTO v_row FROM public.list_upcoming_fixtures() WHERE fixture_id = -2;
  IF v_row.odds_home IS NOT NULL OR v_row.odds_expire_at IS NOT NULL THEN
    RAISE EXCEPTION 'list: a match without odds has odds';
  END IF;

  SELECT * INTO v_row FROM public.list_upcoming_fixtures() WHERE fixture_id = -1;
  IF (v_row.odds_home, v_row.odds_draw, v_row.odds_away) IS DISTINCT FROM (1.85, 3.40, 4.20) THEN
    RAISE EXCEPTION 'list: wrong odds %', v_row;
  END IF;

  RESET ROLE;

  IF v_row.kickoff_at - v_row.betting_closes_at
     <> make_interval(mins => public.app_setting('bet_close_minutes')) THEN
    RAISE EXCEPTION 'list: closing time ignores bet_close_minutes';
  END IF;
  IF v_row.odds_expire_at
     <> now() - interval '1 hour' + make_interval(hours => public.app_setting('odds_stale_hours')) THEN
    RAISE EXCEPTION 'list: odds expiry is not odds_stale_hours after the last download';
  END IF;
  IF v_row.odds_updated_at <> now() - interval '6 days' THEN
    RAISE EXCEPTION 'list: the time of the last change is wrong';
  END IF;

  -- A moved kickoff moves the closing time as well.
  UPDATE public.fixtures SET kickoff_at = now() + interval '3 days' WHERE id = -1;
  SELECT * INTO v_row FROM public.list_upcoming_fixtures() WHERE fixture_id = -1;
  IF v_row.betting_closes_at
     <> now() + interval '3 days' - make_interval(mins => public.app_setting('bet_close_minutes')) THEN
    RAISE EXCEPTION 'list: closing time does not follow the new kickoff';
  END IF;

  BEGIN
    UPDATE public.odds SET home = 1.00 WHERE fixture_id = -1;
    RAISE EXCEPTION 'odds: a value without winnings is accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
END;
$$;

-- The scheduled call is a no-op while the environment is not set up.
DO $$
BEGIN
  DELETE FROM vault.secrets WHERE name IN ('fixtures_sync_url', 'fixtures_sync_secret');
  IF public.trigger_fixtures_sync() IS NOT NULL THEN
    RAISE EXCEPTION 'schedule: sync is called without configuration';
  END IF;
END;
$$;

ROLLBACK;

\echo 'fixtures + odds checks: PASS'
