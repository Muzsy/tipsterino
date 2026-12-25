-- Leagues, fixtures and 1X2 odds, written only by the sync-fixtures Edge Function.
-- Contract is verified by supabase/sql_checks/fixtures_and_odds_checks.sql.
--
-- Clients have no privilege on the tables. They read the match list through
-- public.list_upcoming_fixtures(), which also applies the betting settings.

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
create table public.leagues (
  id integer primary key,
  name text not null check (btrim(name) <> ''),
  country text,
  sort_order integer not null default 100,
  is_enabled boolean not null default true
);

comment on table public.leagues is
  'Offered leagues. The id is the API-Football league id.';
comment on column public.leagues.is_enabled is
  'Disabled leagues are neither synced nor listed.';

create table public.fixtures (
  id bigint primary key,
  league_id integer not null references public.leagues (id),
  season integer not null,
  kickoff_at timestamptz not null,
  status text not null check (status ~ '^[A-Z0-9]{1,5}$'),
  home_team text not null check (btrim(home_team) <> ''),
  away_team text not null check (btrim(away_team) <> ''),
  synced_at timestamptz not null default now()
);

comment on table public.fixtures is
  'Matches from API-Football. The id is the API-Football fixture id.';
comment on column public.fixtures.status is
  'API-Football short status code. Only NS (not started) is open for betting.';

create index fixtures_kickoff_at_idx on public.fixtures (kickoff_at);
create index fixtures_league_id_idx on public.fixtures (league_id);

create table public.odds (
  fixture_id bigint primary key references public.fixtures (id) on delete cascade,
  bookmaker_id integer not null,
  home numeric(8, 2) not null check (home > 1),
  draw numeric(8, 2) not null check (draw > 1),
  away numeric(8, 2) not null check (away > 1),
  updated_at timestamptz not null,
  synced_at timestamptz not null default now()
);

comment on table public.odds is
  'Current 1X2 odds for regular time, from one bookmaker.';
comment on column public.odds.updated_at is
  'When the source last refreshed the odds. Staleness is measured from this.';

-- ---------------------------------------------------------------------------
-- Privileges: server only
-- ---------------------------------------------------------------------------
alter table public.leagues enable row level security;
alter table public.fixtures enable row level security;
alter table public.odds enable row level security;

revoke all on table public.leagues, public.fixtures, public.odds
  from public, anon, authenticated;
grant select, insert, update, delete
  on table public.leagues, public.fixtures, public.odds
  to service_role;

-- ---------------------------------------------------------------------------
-- Starting leagues. Editable on the Supabase dashboard, no app release needed.
-- ---------------------------------------------------------------------------
insert into public.leagues (id, name, country, sort_order) values
  (271, 'NB I', 'Hungary', 10),
  (2, 'UEFA Champions League', null, 20),
  (39, 'Premier League', 'England', 30),
  (140, 'La Liga', 'Spain', 40),
  (135, 'Serie A', 'Italy', 50),
  (78, 'Bundesliga', 'Germany', 60),
  (61, 'Ligue 1', 'France', 70);

-- ---------------------------------------------------------------------------
-- Match list for the app: guests may call it too
-- ---------------------------------------------------------------------------
create function public.list_upcoming_fixtures()
returns table (
  fixture_id bigint,
  league_id integer,
  league_name text,
  league_sort_order integer,
  kickoff_at timestamptz,
  betting_closes_at timestamptz,
  home_team text,
  away_team text,
  odds_home numeric,
  odds_draw numeric,
  odds_away numeric,
  odds_updated_at timestamptz,
  odds_expire_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  with rules as materialized (
    select
      make_interval(mins => public.app_setting('bet_close_minutes')) as close_before,
      make_interval(hours => public.app_setting('odds_stale_hours')) as odds_max_age
  )
  select
    f.id,
    l.id,
    l.name,
    l.sort_order,
    f.kickoff_at,
    f.kickoff_at - r.close_before,
    f.home_team,
    f.away_team,
    o.home,
    o.draw,
    o.away,
    o.updated_at,
    o.updated_at + r.odds_max_age
  from rules r
  cross join public.fixtures f
  join public.leagues l on l.id = f.league_id and l.is_enabled
  left join public.odds o on o.fixture_id = f.id
  where f.status = 'NS'
    and f.kickoff_at > now()
    and f.kickoff_at < now() + interval '7 days'
  order by f.kickoff_at, l.sort_order, f.id;
$$;

revoke all on function public.list_upcoming_fixtures() from public;
grant execute on function public.list_upcoming_fixtures()
  to anon, authenticated, service_role;
