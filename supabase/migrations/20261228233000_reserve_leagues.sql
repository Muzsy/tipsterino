-- Days with few matches are filled from reserve leagues, in their order.
-- Contract is verified by supabase/sql_checks/reserve_leagues_checks.sql.
--
-- A reserve league is enabled too, but sync-fixtures stores only those of its
-- matches that a day needs. So every stored match can be played, as before, and
-- one that was offered stays until its kickoff.

-- ---------------------------------------------------------------------------
-- Leagues
-- ---------------------------------------------------------------------------
alter table public.leagues
  add column is_reserve boolean not null default false;

comment on column public.leagues.is_reserve is
  'While enabled, its matches are stored only for days with fewer matches than fill_days_below, reserve leagues in the order of sort_order.';

-- An admin may have switched one of them on: then it stays an ordinary league.
update public.leagues l
   set sort_order = c.sort_order, is_enabled = true, is_reserve = true
  from (values (103, 210), (113, 220), (71, 300), (253, 310)) as c(id, sort_order)
 where l.id = c.id and not l.is_enabled;

insert into public.leagues (id, name, country, country_code, sort_order, is_enabled, is_reserve) values
  (79, '2. Bundesliga', 'Germany', 'DE', 230, true, true),
  (218, 'Bundesliga', 'Austria', 'AT', 240, true, true),
  (207, 'Super League', 'Switzerland', 'CH', 250, true, true),
  (119, 'Superliga', 'Denmark', 'DK', 260, true, true),
  (197, 'Super League', 'Greece', 'GR', 270, true, true),
  (283, 'Liga I', 'Romania', 'RO', 280, true, true),
  (210, 'HNL', 'Croatia', 'HR', 290, true, true),
  (307, 'Saudi Pro League', 'Saudi Arabia', 'SA', 320, true, true),
  (262, 'Liga MX', 'Mexico', 'MX', 330, true, true),
  (128, 'Liga Profesional', 'Argentina', 'AR', 340, true, true)
on conflict (id) do nothing;

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('fill_days_below', 0, 0, 30,
   'Ha a következő 3 nap valamelyikén ennél kevesebb oddsos meccs van, a tartalék bajnokságok pótolják (0 = kikapcsolva)');

-- Which of the next 3 days need more matches, and how many. Today counts whole,
-- so that a day does not grow again as its matches begin.
create function public.days_to_fill(p_now timestamptz default now())
returns table (starts_at timestamptz, ends_at timestamptz, missing integer)
language sql
stable
security definer
set search_path = ''
as $$
  with days as (
    select (d.day at time zone 'Europe/Budapest') as starts_at,
           ((d.day + interval '1 day') at time zone 'Europe/Budapest') as ends_at
      from (select date_trunc('day', p_now at time zone 'Europe/Budapest')
                     + make_interval(days => n) as day
              from generate_series(0, 2) as n) d
  )
  select d.starts_at, d.ends_at, public.app_setting('fill_days_below') - m.matches
    from days d
    cross join lateral (
      select count(*)::integer as matches
        from public.fixtures f
        join public.leagues l on l.id = f.league_id and l.is_enabled
        join public.odds o on o.fixture_id = f.id
       where f.kickoff_at >= d.starts_at and f.kickoff_at < d.ends_at
         and f.status not in ('TBD', 'PST', 'CANC', 'ABD')
    ) m
   where m.matches < public.app_setting('fill_days_below')
   order by d.starts_at;
$$;

revoke all on function public.days_to_fill(timestamptz) from public, anon, authenticated;
grant execute on function public.days_to_fill(timestamptz) to service_role;

-- A reserve league is listed only while it has a match to play.
drop function public.list_leagues();
create function public.list_leagues()
returns table (
  league_id integer,
  name text,
  country_code text,
  sort_order integer,
  is_featured boolean,
  is_reserve boolean
)
language sql
stable
security definer
set search_path = ''
as $$
  select l.id, l.name, l.country_code, l.sort_order, l.is_featured, l.is_reserve
    from public.leagues l
   where l.is_enabled
     and (not l.is_reserve or exists (
       select 1 from public.fixtures f
        where f.league_id = l.id
          and f.status = 'NS'
          and f.kickoff_at > now()
          and f.kickoff_at < now() + interval '7 days'))
   order by l.sort_order, l.id;
$$;

revoke all on function public.list_leagues() from public;
grant execute on function public.list_leagues() to anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Weekly matches of the shared games
-- ---------------------------------------------------------------------------
create or replace function public.week_fixtures(p_now timestamptz, p_count integer, p_min integer)
returns bigint[]
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_monday timestamp := date_trunc('week', p_now at time zone 'Europe/Budapest');
  v_friday timestamptz := (v_monday + interval '4 days') at time zone 'Europe/Budapest';
  v_fixtures bigint[];
begin
  -- The most open match of each league first, then the second ones, and so on.
  -- Reserve leagues only when the others are not enough.
  select array_agg(c.id) into v_fixtures
    from (
      select f.id
        from public.fixtures f
        join public.leagues l on l.id = f.league_id and l.is_enabled
        join public.odds o on o.fixture_id = f.id
       where f.status = 'NS'
         and f.kickoff_at >= greatest(v_friday, p_now + interval '3 hours')
         and f.kickoff_at < (v_monday + interval '7 days') at time zone 'Europe/Budapest'
         and p_now < o.synced_at + make_interval(hours => public.app_setting('odds_stale_hours'))
       order by l.is_reserve, row_number() over (partition by l.id order by least(o.home, o.draw, o.away) desc, f.id),
                l.sort_order, f.id
       limit p_count
    ) c;
  if coalesce(cardinality(v_fixtures), 0)
       < (case when p_now >= v_friday then least(p_min, p_count) else p_count end) then
    return null;
  end if;
  return v_fixtures;
end;
$$;

-- ---------------------------------------------------------------------------
-- Admin page
-- ---------------------------------------------------------------------------
create or replace function public.staff_list_leagues()
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.require_staff(p_admin => true);
  return query
    select jsonb_build_object(
             'id', l.id,
             'name', l.name,
             'country_code', l.country_code,
             'is_enabled', l.is_enabled,
             'is_reserve', l.is_reserve,
             'matches', m.matches,
             'with_odds', m.with_odds)
      from public.leagues l
      cross join lateral (
        select count(*) as matches, count(o.fixture_id) as with_odds
          from public.fixtures f
          left join public.odds o on o.fixture_id = f.id
         where f.league_id = l.id
           and f.status = 'NS'
           and f.kickoff_at > now()
           and f.kickoff_at < now() + interval '7 days'
      ) m
     order by l.sort_order, l.id;
end;
$$;

-- p_state: on, reserve or off. The change is listed with those of the settings.
create function public.staff_set_league_state(p_league_id integer, p_state text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_league public.leagues;
  v_old text;
begin
  perform public.require_staff(p_admin => true);
  if p_state is null or p_state not in ('on', 'reserve', 'off') then
    raise exception 'unknown state: %', p_state using errcode = 'invalid_parameter_value';
  end if;
  select * into v_league from public.leagues where id = p_league_id for update;
  if not found then
    raise exception 'unknown league: %', p_league_id using errcode = 'no_data_found';
  end if;
  v_old := case when not v_league.is_enabled then 'off'
                when v_league.is_reserve then 'reserve' else 'on' end;
  if v_old = p_state then
    return;
  end if;
  -- Its odds are due at once.
  update public.leagues
     set is_enabled = p_state <> 'off', is_reserve = p_state = 'reserve', odds_synced_at = null
   where id = p_league_id;
  insert into public.app_settings_log
    (source_table, setting, field, old_value, new_value, changed_by)
  values ('leagues', v_league.name, 'enabled', v_old, p_state, auth.uid()::text);
end;
$$;

-- For the earlier version of the app, which knows only on and off.
create or replace function public.staff_set_league(p_league_id integer, p_is_enabled boolean)
returns void
language sql
security definer
set search_path = ''
as $$
  select public.staff_set_league_state(
    p_league_id, case p_is_enabled when true then 'on' when false then 'off' end);
$$;

revoke all on function public.staff_set_league_state(integer, text)
  from public, anon, authenticated, service_role;
grant execute on function public.staff_set_league_state(integer, text) to authenticated;
