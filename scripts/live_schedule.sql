-- Moves the downloads of the live copy away from those of the test site: the two
-- share an API-Football key, whose limit is a few requests a second. Run by
-- vps_release.sh after the migrations, which set the times of the test site.
-- Every time has to stay before the jobs that use what was downloaded.
do $$
declare
  v_job record;
  v_id bigint;
begin
  for v_job in
    select * from (values
      ('sync-fixtures', '17,47 * * * *'),
      ('sync-results', '1-59/5 * * * *'),
      ('sync-match-data', '3-59/5 * * * *'),
      ('sync-predictions', '12,42 * * * *')
    ) as t (name, schedule)
  loop
    select jobid into v_id from cron.job where jobname = v_job.name;
    if v_id is null then
      raise exception 'the job % is missing', v_job.name;
    end if;
    perform cron.alter_job(v_id, schedule := v_job.schedule);
  end loop;
end $$;
