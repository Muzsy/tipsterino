-- pg_cron keeps a row about every run and never deletes any. Some jobs run every
-- minute, so the table would only grow. A week is enough to look into a failure.
select cron.schedule(
  'delete-old-cron-log',
  '47 3 * * 1',
  $$delete from cron.job_run_details where start_time < now() - interval '7 days'$$
);
