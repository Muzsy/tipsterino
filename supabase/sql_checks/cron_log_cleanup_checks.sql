\echo 'cron log cleanup checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO cron.job_run_details (jobid, runid, username, command, start_time) VALUES
  (-1, -1, current_user, 'old', now() - interval '8 days'),
  (-1, -2, current_user, 'recent', now() - interval '6 days');

DO $$
DECLARE
  v_command text;
  v_left text;
BEGIN
  SELECT command INTO v_command FROM cron.job
   WHERE jobname = 'delete-old-cron-log' AND active AND username = current_user;
  IF v_command IS NULL THEN
    RAISE EXCEPTION 'the job delete-old-cron-log is missing';
  END IF;
  EXECUTE v_command;
  SELECT string_agg(command, ', ') INTO v_left FROM cron.job_run_details WHERE jobid = -1;
  IF v_left IS DISTINCT FROM 'recent' THEN
    RAISE EXCEPTION 'rows left: expected recent, got %', v_left;
  END IF;
END $$;

ROLLBACK;

\echo 'cron log cleanup checks: PASS'
