-- Calls the sync-fixtures Edge Function every 30 minutes.
--
-- The address and the shared secret differ per environment, so they live in
-- Vault as fixtures_sync_url and fixtures_sync_secret and never in the repo.
-- Until both are set the job does nothing. See docs/setup/fixtures_sync.md.

create extension if not exists pg_cron with schema pg_catalog;
create extension if not exists pg_net with schema extensions;

create function public.trigger_fixtures_sync()
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_secret text;
begin
  select decrypted_secret into v_url
    from vault.decrypted_secrets where name = 'fixtures_sync_url';
  select decrypted_secret into v_secret
    from vault.decrypted_secrets where name = 'fixtures_sync_secret';

  if v_url is null or v_secret is null then
    return null;
  end if;

  return net.http_post(
    url := v_url,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-sync-secret', v_secret
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 120000
  );
end;
$$;

revoke all on function public.trigger_fixtures_sync()
  from public, anon, authenticated, service_role;

select cron.schedule(
  'sync-fixtures',
  '*/30 * * * *',
  'select public.trigger_fixtures_sync()'
);
