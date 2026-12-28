-- How many players come back, and which games they use, for the admin page. See
-- docs/core_logic/admin.md. Stored is only the day of a visit, for 100 days.

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('visit_stats_enabled', 0, 0, 1,
   'Visszatérési kimutatás: a látogatások napjának gyűjtése (0 = ki, 1 = be)');

create table public.visit_days (
  user_id uuid not null references public.profiles (id) on delete cascade,
  -- By the Hungarian calendar.
  day date not null,
  primary key (user_id, day)
);

create index visit_days_day_idx on public.visit_days (day);

alter table public.visit_days enable row level security;
revoke all on table public.visit_days from public, anon, authenticated, service_role;

-- The app calls it when it is opened.
create function public.record_visit()
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.visit_days (user_id, day)
  select p.id, public.game_day(now())
    from public.profiles p
   where p.id = auth.uid() and public.app_setting('visit_stats_enabled') = 1
  on conflict do nothing;
$$;

create function public.delete_old_visits()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.visit_days where day < public.game_day(now()) - 100;
$$;

-- {"active": players of the last 7 days,
--  "weeks": [{"week", "registered", "day", "week_after", "month"}], latest first,
--  "games": [{"code", "players"}]}
-- A return is {"players", "returned"}: a visit on the next day, on days 7-13 or on
-- days 28-34 after the registration. Only those count whose days are over and who
-- registered since the visits are collected.
create function public.staff_visit_stats()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_today date := public.game_day(now());
  v_first date := (select min(day) from public.visit_days);
  v_since timestamptz := now() - interval '7 days';
begin
  perform public.require_staff(p_admin => true);
  return jsonb_build_object(
    'active', (select count(distinct user_id) from public.visit_days where day > v_today - 7),
    'weeks', (
      with players as (
        select p.id, public.game_day(p.created_at) as day
          from public.profiles p
         where p.created_at > now() - interval '70 days'
      ), returns as (
        select p.id, date_trunc('week', p.day)::date as week, w.code,
               exists (select 1 from public.visit_days v
                        where v.user_id = p.id and v.day between p.day + w.first and p.day + w.last) as returned
          from players p
          cross join (values ('day', 1, 1), ('week_after', 7, 13), ('month', 28, 34)) as w (code, first, last)
         where p.day >= v_first and p.day + w.last < v_today
      ), weeks as (
        select date_trunc('week', p.day)::date as week, count(*) as registered from players p group by 1
      )
      select coalesce(jsonb_agg(jsonb_build_object('week', w.week, 'registered', w.registered) || coalesce(r.windows, '{}')
                                order by w.week desc), '[]')
        from weeks w
        left join lateral (
          select jsonb_object_agg(x.code, jsonb_build_object('players', x.players, 'returned', x.returned)) as windows
            from (select r.code, count(*) as players, count(*) filter (where r.returned) as returned
                    from returns r where r.week = w.week group by r.code) x) r on true),
    'games', (
      select jsonb_agg(jsonb_build_object('code', g.code, 'players', g.players) order by g.players desc, g.code)
        from (
          select 'ticket' as code, count(distinct user_id) as players from public.tickets where created_at > v_since
          union all
          select 'challenge', count(distinct user_id) from public.challenge_participants where joined_at > v_since
          union all
          select 'daily_question', count(distinct user_id) from public.daily_question_answers where answered_at > v_since
          union all
          select 'machine', count(distinct user_id) from public.machine_entries where submitted_at > v_since
          union all
          select 'team_match', count(distinct user_id) from public.team_entries where submitted_at > v_since
        ) g));
end;
$$;

revoke all on function public.record_visit(), public.delete_old_visits(), public.staff_visit_stats()
  from public, anon, authenticated, service_role;
grant execute on function public.record_visit(), public.staff_visit_stats() to authenticated;

select cron.schedule('delete-old-visits', '23 3 * * *', 'select public.delete_old_visits()');
