\echo 'live schedule checks starting...'

-- The script of the live copy knows the jobs by name, so a renamed or new
-- download has to be followed there.
BEGIN;

CREATE TEMP TABLE before_live ON COMMIT DROP AS SELECT jobname, schedule FROM cron.job;

\ir ../../scripts/live_schedule.sql

DO $$
DECLARE
  v_same text;
BEGIN
  SELECT string_agg(j.jobname, ', ') INTO v_same
    FROM cron.job j
    JOIN before_live b USING (jobname, schedule)
   WHERE j.jobname LIKE 'sync-%';
  IF v_same IS NOT NULL THEN
    RAISE EXCEPTION 'the live copy downloads at the same time as the test site: %', v_same;
  END IF;
END $$;

ROLLBACK;

\echo 'live schedule checks passed'
