-- Tips without a stake count in the tasks too: from challenges, the machine and
-- team matches. And every week has a task about a game with somebody.
-- Contract is verified by supabase/sql_checks/free_tips_in_tasks_checks.sql.
-- See docs/core_logic/xp_and_tasks.md.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('free_tips_in_tasks', 0, 0, 2,
   'A tét nélküli tippek is számítanak a feladatokba (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);

-- Every tip of every game in one shape. A new game is added here.
create view public.all_tips with (security_invoker = true) as
  select k.user_id, 'ticket' as game, k.id as game_id, t.fixture_id, t.outcome, t.odds, t.status,
         k.created_at as submitted_at, t.original_kickoff_at as kickoff_at
    from public.ticket_tips t
    join public.tickets k on k.id = t.ticket_id
  union all
  -- Without an opponent it is no game yet: such a tip is never decided.
  select t.user_id, 'challenge', t.challenge_id, t.fixture_id, t.outcome,
         case t.outcome when 'home' then m.home when 'draw' then m.draw else m.away end,
         case when m.result is null or c.status not in ('accepted', 'finished') then 'open'
              when m.result = 'void' then 'void'
              when m.result = t.outcome then 'won' else 'lost' end,
         t.submitted_at, m.original_kickoff_at
    from public.challenge_tips t
    join public.challenges c on c.id = t.challenge_id
    join public.challenge_fixtures m on m.challenge_id = t.challenge_id and m.fixture_id = t.fixture_id
  union all
  select t.user_id, 'machine', t.round_id, t.fixture_id, t.outcome,
         case t.outcome when 'home' then m.home when 'draw' then m.draw else m.away end,
         case when m.result is null then 'open' when m.result = 'void' then 'void'
              when m.result = t.outcome then 'won' else 'lost' end,
         t.submitted_at, m.original_kickoff_at
    from public.machine_tips t
    join public.machine_round_fixtures m on m.round_id = t.round_id and m.fixture_id = t.fixture_id
  union all
  select t.user_id, 'team', t.round_id, t.fixture_id, t.outcome,
         case t.outcome when 'home' then m.home when 'draw' then m.draw else m.away end,
         case when m.result is null then 'open' when m.result = 'void' then 'void'
              when m.result = t.outcome then 'won' else 'lost' end,
         t.submitted_at, m.original_kickoff_at
    from public.team_tips t
    join public.team_round_fixtures m on m.round_id = t.round_id and m.fixture_id = t.fixture_id;

revoke all on public.all_tips from public, anon, authenticated, service_role;

-- The same as before, now from the view.
create or replace function public.decided_tips(p_user_id uuid)
returns table (fixture_id bigint, kickoff_at timestamptz, odds numeric, is_hit boolean)
language sql
stable
security definer
set search_path = ''
as $$
  select t.fixture_id, min(t.kickoff_at), max(t.odds),
         count(distinct t.outcome) = 1 and bool_or(t.status = 'won')
    from public.all_tips t
   where t.user_id = p_user_id and t.status in ('won', 'lost')
   group by t.fixture_id;
$$;

-- `games`: challenges, machine rounds and team matches the player joined.
-- `game_hits`: hits in those, whatever the switch says.
alter table public.tasks
  drop constraint tasks_metric_check,
  add constraint tasks_metric_check check (metric in (
    'ticket_leagues', 'matches', 'leagues', 'active_days', 'hits', 'challenges',
    'question_answers', 'question_hits', 'games', 'game_hits')),
  -- One of these is offered every week.
  add column is_shared boolean not null default false,
  add constraint tasks_shared_is_weekly check (not is_shared or period = 'week');

insert into public.tasks (code, period, metric, target, xp, title_hu, title_en, requires_setting, is_shared) values
  ('weekly_game', 'week', 'games', 1, 40,
   'Játssz egyet egy barátod vagy a gép ellen',
   'Play once against a friend or the machine', 'machine_enabled', true),
  ('weekly_two_games', 'week', 'games', 2, 50,
   'Játssz kétszer a barátaid vagy a gép ellen',
   'Play twice against your friends or the machine', 'machine_enabled', true),
  ('weekly_game_hits', 'week', 'game_hits', 3, 60,
   'Találj el három meccset a barátaid vagy a gép ellen',
   'Get three matches right against your friends or the machine', 'machine_enabled', true);

create or replace function public.task_progress(
  p_task public.tasks, p_starts_at timestamptz, p_ends_at timestamptz, p_user_id uuid default null)
returns table (user_id uuid, progress bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if p_task.metric in ('hits', 'game_hits') then
    return query
      select m.user_id, count(*)
        from (
          select t.user_id
            from public.all_tips t
            join public.fixtures f on f.id = t.fixture_id
            left join public.fixture_details d on d.fixture_id = f.id
           where t.kickoff_at >= p_starts_at and t.kickoff_at < p_ends_at
             and (p_user_id is null or t.user_id = p_user_id)
             and case when p_task.metric = 'game_hits' then t.game <> 'ticket'
                      else t.game = 'ticket' or public.setting_on_for('free_tips_in_tasks', t.user_id) end
             and (p_task.min_goals is null or f.home_goals + f.away_goals >= p_task.min_goals)
             -- The leader at half-time did not win.
             and (p_task.is_comeback is not true
                  or (d.halftime_home <> d.halftime_away
                      and sign(d.halftime_home - d.halftime_away)
                            <> sign(f.home_goals - f.away_goals)))
           group by t.user_id, t.fixture_id
          having count(distinct t.outcome) = 1
             and bool_or(t.status = 'won'
                         and (p_task.outcome is null or t.outcome = p_task.outcome)
                         and (p_task.min_odds is null or t.odds >= p_task.min_odds))
        ) m
       group by m.user_id;
  elsif p_task.metric in ('question_answers', 'question_hits') then
    return query
      select a.user_id, count(*)
        from public.daily_question_answers a
        join public.daily_questions q on q.id = a.question_id
       where q.closes_at >= p_starts_at and q.closes_at < p_ends_at
         and (p_user_id is null or a.user_id = p_user_id)
         and (p_task.metric = 'question_answers' or a.answer = q.correct_answer)
       group by a.user_id;
  elsif p_task.metric in ('challenges', 'games') then
    return query
      select g.user_id, count(*)
        from (
          select c.user_id, c.joined_at from public.challenge_participants c
          union all
          select e.user_id, e.submitted_at from public.machine_entries e where p_task.metric = 'games'
          union all
          select e.user_id, e.submitted_at from public.team_entries e where p_task.metric = 'games'
        ) g
       where g.joined_at >= p_starts_at and g.joined_at < p_ends_at
         and (p_user_id is null or g.user_id = p_user_id)
       group by g.user_id;
  else
    return query
      with tips as (
        select t.user_id, t.game_id, t.submitted_at, f.id as fixture_id, f.league_id
          from public.all_tips t
          join public.fixtures f on f.id = t.fixture_id
         where t.submitted_at >= p_starts_at and t.submitted_at < p_ends_at
           and (p_user_id is null or t.user_id = p_user_id)
           and (t.game = 'ticket'
                or (p_task.metric <> 'ticket_leagues'
                    and public.setting_on_for('free_tips_in_tasks', t.user_id)))
           and (p_task.outcome is null or t.outcome = p_task.outcome)
           and (p_task.min_odds is null or t.odds >= p_task.min_odds)
      ), counted as (
        select s.user_id,
               count(distinct case p_task.metric
                 when 'active_days'
                   then (s.submitted_at at time zone 'Europe/Budapest')::date::text
                 when 'matches' then s.fixture_id::text
                 else s.league_id::text
               end) as n
          from tips s
         -- The best ticket counts, not all of them together.
         group by s.user_id, case when p_task.metric = 'ticket_leagues' then s.game_id end
      )
      select c.user_id, max(c.n) from counted c group by c.user_id;
  end if;
end;
$$;

create or replace function public.open_task_rounds()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_period text;
  v_bounds record;
  v_with_shared boolean;
begin
  foreach v_period in array array['day', 'week'] loop
    select * into v_bounds from public.period_bounds(v_period, now());
    continue when exists (
      select 1 from public.task_rounds r
       where r.starts_at = v_bounds.starts_at and r.ends_at = v_bounds.ends_at);

    -- Only one session chooses, the others find its choice.
    perform pg_advisory_xact_lock(hashtext('open_task_rounds'));
    continue when exists (
      select 1 from public.task_rounds r
       where r.starts_at = v_bounds.starts_at and r.ends_at = v_bounds.ends_at);

    -- The shared tasks can be done without a friend, so they need the machine.
    v_with_shared := public.setting_on_for_all('free_tips_in_tasks')
                     and public.setting_on_for_all('machine_enabled');

    insert into public.task_rounds (task_code, starts_at, ends_at)
    select c.code, v_bounds.starts_at, v_bounds.ends_at
      from (
        select t.code, t.is_shared, o.last_at,
               row_number() over (partition by t.is_shared
                                  order by o.last_at nulls first,
                                           md5(t.code || v_bounds.starts_at::text)) as place
          from public.tasks t
          cross join lateral (
            select max(r.starts_at) as last_at from public.task_rounds r where r.task_code = t.code) o
         where t.period = v_period
           and t.is_enabled
           and (t.requires_setting is null or public.setting_on_for_all(t.requires_setting))
           -- With the shared ones, nothing that needs a friend.
           and case when t.is_shared then v_with_shared
                    else t.metric <> 'challenges' or not v_with_shared end
           -- Without a match in the period nothing could be hit.
           and (t.metric not in ('hits', 'game_hits') or exists (
             select 1
               from public.fixtures f
               join public.leagues l on l.id = f.league_id and l.is_enabled
              where f.status = 'NS' and f.kickoff_at > now() and f.kickoff_at < v_bounds.ends_at))
      ) c
     where not c.is_shared or c.place = 1
     order by c.is_shared desc, c.place
     limit public.app_setting(case v_period when 'day' then 'tasks_per_day' else 'tasks_per_week' end);
  end loop;
end;
$$;
