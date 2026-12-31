-- The tables of the season before were only downloaded when a table of this season was due
-- too. Now they are asked for on their own, five leagues every five minutes.
-- Contract is verified by supabase/sql_checks/more_less_checks.sql.
-- See docs/core_logic/match_data.md.

-- What "Több vagy kevesebb?" still misses. Once a season for each league; one that the
-- source does not have is asked for again after a week.
create function public.leagues_due_for_previous_table()
returns table (league_id integer, season integer)
language sql
stable
security definer
set search_path = ''
as $$
  select t.league_id, t.season - 1
    from public.league_tables t
    join public.leagues x on x.id = t.league_id and x.is_enabled
    left join public.previous_league_tables p on p.league_id = t.league_id
   where public.app_setting('match_data_enabled') = 1
     and (select s.value from public.app_settings s where s.key = 'more_less_enabled') > 0
     and p.season is distinct from t.season - 1
     and coalesce(x.previous_table_requested_at, '-infinity') <= now() - interval '7 days'
   order by t.league_id
   limit 5;
$$;

create or replace function public.claim_previous_tables_due()
returns table (league_id integer, season integer)
language sql
security definer
set search_path = ''
as $$
  update public.leagues l
     set previous_table_requested_at = now()
    from public.leagues_due_for_previous_table() d
   where l.id = d.league_id
  returning l.id, d.season;
$$;

-- The same as before, with the season before.
create or replace function public.trigger_match_data_sync()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.fixtures_due_for_details()) then
    perform public.call_sync_function('{"task": "details"}');
  end if;
  if exists (select 1 from public.fixtures_due_for_absences()) then
    perform public.call_sync_function('{"task": "absences"}');
  end if;
  if exists (select 1 from public.leagues_due_for_table())
     or exists (select 1 from public.leagues_due_for_previous_table()) then
    perform public.call_sync_function('{"task": "tables"}');
  end if;
  if exists (select 1 from public.clubs_due_for_crest()) then
    perform public.call_sync_function('{"task": "crests"}');
  end if;
end;
$$;

revoke all on function public.leagues_due_for_previous_table()
  from public, anon, authenticated, service_role;
