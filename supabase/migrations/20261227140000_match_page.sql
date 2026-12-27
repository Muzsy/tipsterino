-- The page of a match: who will miss it, and everything the app shows on it.
-- Contract is verified by supabase/sql_checks/match_page_checks.sql.
-- See docs/core_logic/match_data.md. Behind match_data_enabled, like the rest.

-- ---------------------------------------------------------------------------
-- Absent players
-- ---------------------------------------------------------------------------
alter table public.fixtures add column absences_requested_at timestamptz;
comment on column public.fixtures.absences_requested_at is
  'When the absent players were last asked for, successfully or not.';

create table public.fixture_absences (
  fixture_id bigint primary key references public.fixtures (id) on delete cascade,
  players jsonb not null check (jsonb_typeof(players) = 'array'),
  synced_at timestamptz not null
);

comment on table public.fixture_absences is
  'Players who miss a match. An empty list can also mean that the source does not follow the league.';
comment on column public.fixture_absences.players is
  'AbsenceRow list of supabase/functions/sync-fixtures/match_data.ts. Injuries and illnesses are never stored, only that the player is out.';

alter table public.fixture_absences enable row level security;
revoke all on table public.fixture_absences from public, anon, authenticated, service_role;
grant select, insert, update on table public.fixture_absences to service_role;

-- The source refreshes the absences every few hours.
create function public.fixtures_due_for_absences()
returns setof bigint
language sql
stable
security definer
set search_path = ''
as $$
  select f.id
    from public.fixtures f
    join public.leagues l on l.id = f.league_id and l.is_enabled
   where public.app_setting('match_data_enabled') = 1
     and f.status = 'NS'
     and f.kickoff_at between now() and now() + interval '2 days'
     and coalesce(f.absences_requested_at, '-infinity') <= now() - interval '4 hours'
   order by f.kickoff_at, f.id
   limit 60;
$$;

create function public.claim_absences_due()
returns setof bigint
language sql
security definer
set search_path = ''
as $$
  update public.fixtures
     set absences_requested_at = now()
   where id in (select public.fixtures_due_for_absences())
  returning id;
$$;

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
  if exists (select 1 from public.leagues_due_for_table()) then
    perform public.call_sync_function('{"task": "tables"}');
  end if;
  if exists (select 1 from public.clubs_due_for_crest()) then
    perform public.call_sync_function('{"task": "crests"}');
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Reading: guests too, like the match list
-- ---------------------------------------------------------------------------

-- Null while switched off, or when there is no such match. The parts that are not
-- known are null.
create function public.get_match(p_fixture_id bigint)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
           'fixture_id', f.id,
           'league_id', l.id,
           'league_name', l.name,
           'kickoff_at', f.kickoff_at,
           'status', f.status,
           'home_team', f.home_team,
           'away_team', f.away_team,
           'home_club_id', f.home_club_id,
           'away_club_id', f.away_club_id,
           'home_goals', f.home_goals,
           'away_goals', f.away_goals,
           'home_place', (select e from jsonb_array_elements(t.standings) e
                           where (e ->> 'club_id')::integer = f.home_club_id limit 1),
           'away_place', (select e from jsonb_array_elements(t.standings) e
                           where (e ->> 'club_id')::integer = f.away_club_id limit 1),
           'absences', a.players,
           'details', case when d.fixture_id is not null then jsonb_build_object(
             'halftime_home', d.halftime_home,
             'halftime_away', d.halftime_away,
             'venue', d.venue,
             'city', d.city,
             'referee', d.referee,
             'events', d.events,
             'lineups', d.lineups,
             'statistics', d.statistics) end)
    from public.fixtures f
    join public.leagues l on l.id = f.league_id and l.is_enabled
    left join public.league_tables t on t.league_id = f.league_id and t.season = f.season
    left join public.fixture_absences a on a.fixture_id = f.id
    left join public.fixture_details d on d.fixture_id = f.id
   where f.id = p_fixture_id
     and public.app_setting('match_data_enabled') = 1;
$$;

revoke all on function
  public.fixtures_due_for_absences(),
  public.claim_absences_due(),
  public.get_match(bigint)
  from public, anon, authenticated, service_role;
grant execute on function public.claim_absences_due() to service_role;
grant execute on function public.get_match(bigint) to anon, authenticated, service_role;
