-- The tip helper: short facts under a match while the player tips. It never says
-- what to tip.
-- Contract is verified by supabase/sql_checks/tip_helper_checks.sql.
-- See docs/core_logic/tip_helper.md. The facts of the match need match_data_enabled.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('tip_helper_enabled', 0, 0, 2, 'Tippsegéd a meccsek alatt (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);
insert into public.app_settings (key, value, min_value, max_value, description) values
  ('tip_helper_min_tips', 5, 1, 1000, 'Tippsegéd: ennyi eldőlt tipp után szól a játékos saját múltjáról');

-- Who sees the own past: everybody signed in for now. When the membership starts,
-- this is the only place to change. The facts of the match have to stay free, the
-- source does not let us sell them.
create function public.sees_own_tip_past(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.setting_on_for('tip_helper_enabled', p_user_id);
$$;

-- What is known about the matches that can be tipped on:
--   [{"fixture_id",
--     "home": {"rank", "group", "form", "absent"}, "away": {…},
--     "own": {"side": "home" | "away" | null, "tips", "hits"} | null}]
-- "absent" is how many players surely miss the match. "own" is how the tips of the
-- caller on a win of that team went, or without a side, those in the league. A match
-- about which nothing is known is left out. Null while switched off.
create function public.get_tip_hints()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with places as materialized (
    select t.league_id, t.season, (e ->> 'club_id')::integer as club_id,
           (e ->> 'rank')::integer as rank, e ->> 'group' as group_name, e ->> 'form' as form
      from public.league_tables t
      cross join jsonb_array_elements(t.standings) e
     where public.app_setting('match_data_enabled') = 1
  ),
  -- The decided tips of the caller from every game. A match counts once; one with
  -- different tips on it is left out. Cup tips are not in all_tips, because they
  -- must not earn anything.
  own_tips as (
    select t.fixture_id, t.outcome, t.status = 'won' as is_hit
      from public.all_tips t
     where t.user_id = auth.uid() and t.status in ('won', 'lost')
    union all
    select t.fixture_id, t.outcome, t.outcome = m.result
      from public.cup_tips t
      join public.cup_round_fixtures m on m.round_id = t.round_id and m.fixture_id = t.fixture_id
     where t.user_id = auth.uid() and m.result <> 'void'
  ),
  tips as materialized (
    select f.league_id, bool_or(t.is_hit) as is_hit,
           case min(t.outcome) when 'home' then f.home_club_id when 'away' then f.away_club_id end as club_id
      from own_tips t
      join public.fixtures f on f.id = t.fixture_id
     where public.sees_own_tip_past(auth.uid())
     group by f.id
    having count(distinct t.outcome) = 1
  ),
  -- A club can be in several leagues, its tips count from all of them.
  by_club as (
    select club_id, count(*) as tips, count(*) filter (where is_hit) as hits
      from tips where club_id is not null group by club_id
    having count(*) >= public.app_setting('tip_helper_min_tips')
  ),
  by_league as (
    select league_id, count(*) as tips, count(*) filter (where is_hit) as hits
      from tips group by league_id
    having count(*) >= public.app_setting('tip_helper_min_tips')
  ),
  hints as (
    select f.id, f.kickoff_at,
           (select jsonb_build_object('rank', p.rank, 'group', p.group_name, 'form', p.form)
              from places p
             where p.league_id = f.league_id and p.season = f.season and p.club_id = f.home_club_id
             limit 1) as home_place,
           (select jsonb_build_object('rank', p.rank, 'group', p.group_name, 'form', p.form)
              from places p
             where p.league_id = f.league_id and p.season = f.season and p.club_id = f.away_club_id
             limit 1) as away_place,
           (select count(*) from jsonb_array_elements(a.players) x
             where (x ->> 'club_id')::integer = f.home_club_id and not (x ->> 'is_doubtful')::boolean) as home_absent,
           (select count(*) from jsonb_array_elements(a.players) x
             where (x ->> 'club_id')::integer = f.away_club_id and not (x ->> 'is_doubtful')::boolean) as away_absent,
           coalesce(
             (select jsonb_build_object('tips', c.tips, 'hits', c.hits,
                       'side', case when c.club_id = f.home_club_id then 'home' else 'away' end)
                from by_club c where c.club_id in (f.home_club_id, f.away_club_id)
               order by c.tips desc, c.club_id = f.home_club_id desc limit 1),
             (select jsonb_build_object('tips', l.tips, 'hits', l.hits, 'side', null)
                from by_league l where l.league_id = f.league_id)) as own
      from public.fixtures f
      join public.leagues l on l.id = f.league_id and l.is_enabled
      left join public.fixture_absences a
        on a.fixture_id = f.id and public.app_setting('match_data_enabled') = 1
     where f.status = 'NS'
       and f.kickoff_at > now()
       and f.kickoff_at < now() + interval '8 days'
  )
  select case when public.app_setting('tip_helper_enabled') = 1 then
           coalesce(jsonb_agg(jsonb_build_object(
             'fixture_id', h.id,
             'home', coalesce(h.home_place, '{}') || jsonb_build_object('absent', h.home_absent),
             'away', coalesce(h.away_place, '{}') || jsonb_build_object('absent', h.away_absent),
             'own', h.own) order by h.kickoff_at, h.id), '[]') end
    from hints h
   where h.home_place is not null or h.away_place is not null
      or h.home_absent > 0 or h.away_absent > 0 or h.own is not null;
$$;

revoke all on function
  public.sees_own_tip_past(uuid),
  public.get_tip_hints()
  from public, anon, authenticated, service_role;
grant execute on function public.get_tip_hints() to authenticated;
