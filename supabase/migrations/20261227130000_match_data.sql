-- Match details, league tables and club crests from API-Football.
-- Contract is verified by supabase/sql_checks/match_data_checks.sql.
-- See docs/core_logic/match_data.md.
--
-- Switched off at first. While a switch is off, nothing is downloaded for it and
-- nothing is shown. Crests have their own switch, because they belong to the clubs.

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('match_data_enabled', 0, 0, 1, 'Meccsadatok, tabella, góllövőlista (0 = ki, 1 = be); bekapcsolva több API-hívás fogy, az ingyenes csomag kevés hozzá'),
  ('club_crests_enabled', 0, 0, 1, 'Csapatcímerek a rajzolt mezek helyett (0 = ki, 1 = be)');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
create table public.clubs (
  id integer primary key,
  name text not null check (btrim(name) <> ''),
  crest bytea check (octet_length(crest) <= 200000),
  crest_synced_at timestamptz,
  crest_requested_at timestamptz,
  constraint clubs_crest_dated check ((crest is null) = (crest_synced_at is null))
);

comment on table public.clubs is
  'Football clubs. The id is the API-Football team id. Not the teams of friends (public.teams).';
comment on column public.clubs.crest is
  'PNG image, kept here so that the app never contacts the provider.';

alter table public.fixtures
  add column home_club_id integer,
  add column away_club_id integer,
  add column details_requested_at timestamptz;

comment on column public.fixtures.home_club_id is
  'Id in public.clubs. Null for matches stored before clubs were known.';
comment on column public.fixtures.details_requested_at is
  'When the match details were last asked for, successfully or not.';

create table public.fixture_details (
  fixture_id bigint primary key references public.fixtures (id) on delete cascade,
  status text not null,
  halftime_home smallint check (halftime_home >= 0),
  halftime_away smallint check (halftime_away >= 0),
  round text,
  venue text,
  city text,
  referee text,
  events jsonb not null default '[]' check (jsonb_typeof(events) = 'array'),
  lineups jsonb check (jsonb_typeof(lineups) = 'object'),
  statistics jsonb check (jsonb_typeof(statistics) = 'object'),
  synced_at timestamptz not null,
  constraint fixture_details_halftime_together
    check ((halftime_home is null) = (halftime_away is null))
);

comment on table public.fixture_details is
  'What happened in a match. The shape of the JSON columns is in supabase/functions/sync-fixtures/match_data.ts.';
comment on column public.fixture_details.status is
  'Status of the match at the time of this download.';

create table public.league_tables (
  league_id integer primary key references public.leagues (id) on delete cascade,
  season integer not null,
  standings jsonb not null default '[]' check (jsonb_typeof(standings) = 'array'),
  scorers jsonb not null default '[]' check (jsonb_typeof(scorers) = 'array'),
  synced_at timestamptz not null
);

comment on table public.league_tables is
  'Standings and top scorers of the current season of each league.';

alter table public.leagues add column table_requested_at timestamptz;
comment on column public.leagues.table_requested_at is
  'When the table was last asked for, successfully or not.';

alter table public.clubs enable row level security;
alter table public.fixture_details enable row level security;
alter table public.league_tables enable row level security;

revoke all on table public.clubs, public.fixture_details, public.league_tables
  from public, anon, authenticated, service_role;
grant select, insert, update on table public.clubs, public.fixture_details, public.league_tables
  to service_role;

-- ---------------------------------------------------------------------------
-- What to download now
-- ---------------------------------------------------------------------------

-- Lineups appear in the last hour before the kickoff. After the match the source
-- is asked until it reports the end, ever more rarely and for at most 3 days, and
-- once more 6 hours after the kickoff, because statistics are corrected by then.
create function public.fixtures_due_for_details()
returns setof bigint
language sql
stable
security definer
set search_path = ''
as $$
  select f.id
    from public.fixtures f
    join public.leagues l on l.id = f.league_id and l.is_enabled
    left join public.fixture_details d on d.fixture_id = f.id
    cross join lateral (
      select coalesce(f.details_requested_at, '-infinity') as asked_at,
             f.kickoff_at + interval '110 minutes' as end_at,
             f.kickoff_at + interval '6 hours' as corrected_at
    ) t
   where public.app_setting('match_data_enabled') = 1
     and f.status not in ('TBD', 'PST', 'CANC', 'ABD', 'AWD', 'WO')
     and f.kickoff_at between now() - interval '3 days' and now() + interval '1 hour'
     and case
       when now() < f.kickoff_at then
         d.lineups is null and t.asked_at <= now() - interval '10 minutes'
       when now() < t.end_at then false
       when d.status in ('FT', 'AET', 'PEN') then
         now() >= t.corrected_at and t.asked_at < t.corrected_at
       else
         t.asked_at <= now() - greatest(interval '10 minutes', (now() - t.end_at) / 6)
     end
   order by f.kickoff_at desc, f.id
   limit 60;
$$;

-- Once a day, and within an hour after a match of the league ended.
create function public.leagues_due_for_table()
returns table (league_id integer, season integer)
language sql
stable
security definer
set search_path = ''
as $$
  select l.id, max(f.season)
    from public.leagues l
    join public.fixtures f on f.league_id = l.id
   where public.app_setting('match_data_enabled') = 1
     and l.is_enabled
   group by l.id
  having coalesce(l.table_requested_at, '-infinity') <= now() - interval '1 day'
      or (l.table_requested_at <= now() - interval '1 hour'
          and bool_or(f.kickoff_at + interval '110 minutes'
                        between l.table_requested_at and now()))
   order by l.id;
$$;

-- Crests that are missing, or could not be downloaded a week ago.
create function public.clubs_due_for_crest()
returns setof integer
language sql
stable
security definer
set search_path = ''
as $$
  select c.id
    from public.clubs c
   where public.app_setting('club_crests_enabled') = 1
     and c.crest is null
     and coalesce(c.crest_requested_at, '-infinity') <= now() - interval '7 days'
   order by c.id
   limit 20;
$$;

-- The same for the Edge Function. Marks them as asked for, so that a failing
-- source is not asked more often either.
create function public.claim_details_due()
returns setof bigint
language sql
security definer
set search_path = ''
as $$
  update public.fixtures
     set details_requested_at = now()
   where id in (select public.fixtures_due_for_details())
  returning id;
$$;

create function public.claim_tables_due()
returns table (league_id integer, season integer)
language sql
security definer
set search_path = ''
as $$
  update public.leagues l
     set table_requested_at = now()
    from public.leagues_due_for_table() d
   where l.id = d.league_id
  returning l.id, d.season;
$$;

create function public.claim_crests_due()
returns setof integer
language sql
security definer
set search_path = ''
as $$
  update public.clubs
     set crest_requested_at = now()
   where id in (select public.clubs_due_for_crest())
  returning id;
$$;

-- ---------------------------------------------------------------------------
-- Reading: guests too, like the match list
-- ---------------------------------------------------------------------------

-- Null while switched off, or when the league has no table yet.
create function public.get_league_table(p_league_id integer)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
           'league_id', l.id,
           'league_name', l.name,
           'season', t.season,
           'synced_at', t.synced_at,
           'standings', t.standings,
           'scorers', t.scorers)
    from public.league_tables t
    join public.leagues l on l.id = t.league_id and l.is_enabled
   where l.id = p_league_id
     and public.app_setting('match_data_enabled') = 1;
$$;

-- Clubs with a crest. The app finds the crest by the name, which every list
-- already has; a name shared by two clubs is left out.
create function public.list_club_crests()
returns table (club_id integer, name text, version bigint)
language sql
stable
security definer
set search_path = ''
as $$
  select min(c.id), c.name, max(extract(epoch from c.crest_synced_at)::bigint)
    from public.clubs c
   where public.app_setting('club_crests_enabled') = 1
   group by c.name
  having count(*) = 1 and count(c.crest) = 1
   order by c.name;
$$;

-- PostgREST sends a function with this return type as an image.
create domain public."image/png" as bytea;

-- The version only makes the address change with the image, so that browsers can
-- keep it for good.
create function public.club_crest(p_club_id integer, p_version bigint default null)
returns public."image/png"
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_crest bytea;
begin
  select c.crest into v_crest
    from public.clubs c
   where c.id = p_club_id and public.app_setting('club_crests_enabled') = 1;
  if v_crest is null then
    raise exception 'crest_not_found' using errcode = 'PT404';
  end if;
  perform set_config('response.headers',
    '[{"Cache-Control": "public, max-age=31536000, immutable"}]', true);
  return v_crest;
end;
$$;

-- ---------------------------------------------------------------------------
-- Schedule
-- ---------------------------------------------------------------------------

-- Calls the Edge Function only when there is something to download.
create function public.trigger_match_data_sync()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.fixtures_due_for_details()) then
    perform public.call_sync_function('{"task": "details"}');
  end if;
  if exists (select 1 from public.leagues_due_for_table()) then
    perform public.call_sync_function('{"task": "tables"}');
  end if;
  if exists (select 1 from public.clubs_due_for_crest()) then
    perform public.call_sync_function('{"task": "crests"}');
  end if;
end;
$$;

revoke all on function
  public.fixtures_due_for_details(),
  public.leagues_due_for_table(),
  public.clubs_due_for_crest(),
  public.claim_details_due(),
  public.claim_tables_due(),
  public.claim_crests_due(),
  public.get_league_table(integer),
  public.list_club_crests(),
  public.club_crest(integer, bigint),
  public.trigger_match_data_sync()
  from public, anon, authenticated, service_role;
grant execute on function
  public.claim_details_due(),
  public.claim_tables_due(),
  public.claim_crests_due()
  to service_role;
grant execute on function
  public.get_league_table(integer),
  public.list_club_crests(),
  public.club_crest(integer, bigint)
  to anon, authenticated, service_role;

select cron.schedule('sync-match-data', '4-59/5 * * * *', 'select public.trigger_match_data_sync()');
