-- More leagues, a switch for each on the admin page, and odds that are downloaded
-- less often, because every league costs 1-4 requests of the shared daily quota.
-- Contract is verified by supabase/sql_checks/leagues_checks.sql.

-- ---------------------------------------------------------------------------
-- Leagues
-- ---------------------------------------------------------------------------
alter table public.leagues
  add column country_code text check (country_code ~ '^[A-Z]{2}(-[A-Z]{3})?$'),
  add column is_featured boolean not null default false,
  add column odds_synced_at timestamptz;

comment on column public.leagues.country_code is
  'ISO 3166 code (GB-ENG, GB-SCT for the parts of the United Kingdom), EU for the European cups. The app writes the name of the country in its own language.';
comment on column public.leagues.is_featured is
  'Shown open in the match list to those who have not chosen their own leagues.';
comment on column public.leagues.odds_synced_at is
  'When the odds of the league were last downloaded without an error.';

update public.leagues l
   set country_code = c.code, is_featured = true
  from (values (271, 'HU'), (2, 'EU'), (39, 'GB-ENG'), (140, 'ES'), (135, 'IT'),
               (78, 'DE'), (61, 'FR')) as c(id, code)
 where l.id = c.id;

-- The source had no odds of the disabled ones on 2026-12-28: their season had not
-- started, or their next round was too far. They can be switched on by an admin.
insert into public.leagues (id, name, country, country_code, sort_order, is_enabled) values
  (3, 'UEFA Europa League', null, 'EU', 110, false),
  (848, 'UEFA Conference League', null, 'EU', 120, false),
  (5, 'UEFA Nations League', null, 'EU', 130, false),
  (40, 'Championship', 'England', 'GB-ENG', 140, true),
  (88, 'Eredivisie', 'Netherlands', 'NL', 150, true),
  (94, 'Primeira Liga', 'Portugal', 'PT', 160, true),
  (203, 'Süper Lig', 'Turkey', 'TR', 170, true),
  (144, 'Belgian Pro League', 'Belgium', 'BE', 180, true),
  (179, 'Scottish Premiership', 'Scotland', 'GB-SCT', 190, true),
  (188, 'A-League', 'Australia', 'AU', 200, true),
  (103, 'Eliteserien', 'Norway', 'NO', 210, false),
  (113, 'Allsvenskan', 'Sweden', 'SE', 220, false),
  (71, 'Brasileirão Série A', 'Brazil', 'BR', 230, false),
  (253, 'MLS', 'USA', 'US', 240, false)
on conflict (id) do update
  set country_code = excluded.country_code;

-- The leagues to choose from, also those without a match in the coming week.
create function public.list_leagues()
returns table (
  league_id integer,
  name text,
  country_code text,
  sort_order integer,
  is_featured boolean
)
language sql
stable
security definer
set search_path = ''
as $$
  select l.id, l.name, l.country_code, l.sort_order, l.is_featured
    from public.leagues l
   where l.is_enabled
   order by l.sort_order, l.id;
$$;

revoke all on function public.list_leagues() from public;
grant execute on function public.list_leagues() to anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Odds: every two hours by default
-- ---------------------------------------------------------------------------
insert into public.app_settings (key, value, min_value, max_value, description) values
  ('odds_refresh_minutes', 120, 30, 240,
   'Ennyi percenként frissülnek az oddsok (a gyakoribb több API-hívást használ)');

-- The matches are downloaded every 30 minutes, the odds only of these leagues.
-- Ten minutes of grace, because the runs do not start to the second.
create function public.leagues_due_for_odds()
returns setof integer
language sql
stable
security definer
set search_path = ''
as $$
  select l.id
    from public.leagues l
   where l.is_enabled
     and coalesce(l.odds_synced_at, '-infinity')
           <= now() - make_interval(mins => public.app_setting('odds_refresh_minutes') - 10)
   order by l.id;
$$;

revoke all on function public.leagues_due_for_odds() from public, anon, authenticated;
grant execute on function public.leagues_due_for_odds() to service_role;

-- ---------------------------------------------------------------------------
-- Admin page
-- ---------------------------------------------------------------------------

-- Every league with its matches of the coming 7 days, and how many have odds.
create function public.staff_list_leagues()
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

-- The change is listed with the changes of the settings.
create function public.staff_set_league(p_league_id integer, p_is_enabled boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text;
begin
  perform public.require_staff(p_admin => true);
  if p_is_enabled is null
     or not exists (select 1 from public.leagues where id = p_league_id) then
    raise exception 'unknown league: %', p_league_id using errcode = 'no_data_found';
  end if;
  -- Switched on again, its odds are due at once.
  update public.leagues
     set is_enabled = p_is_enabled, odds_synced_at = null
   where id = p_league_id and is_enabled <> p_is_enabled
  returning name into v_name;
  if v_name is not null then
    insert into public.app_settings_log
      (source_table, setting, field, old_value, new_value, changed_by)
    values ('leagues', v_name, 'enabled', (not p_is_enabled)::text, p_is_enabled::text,
            auth.uid()::text);
  end if;
end;
$$;

revoke all on function
  public.staff_list_leagues(),
  public.staff_set_league(integer, boolean)
  from public, anon, authenticated, service_role;
grant execute on function
  public.staff_list_leagues(),
  public.staff_set_league(integer, boolean)
  to authenticated;
