-- Badges: lasting marks of what a user has reached, with a one-time XP reward.
-- Contract is verified by supabase/sql_checks/badges_checks.sql.
-- See docs/core_logic/badges.md.
--
-- Switched off at first.

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('badges_enabled', 0, 0, 1, 'Jelvények (0 = ki, 1 = be)');

create table public.badges (
  -- The app has the name and the picture of every code.
  code text primary key check (code ~ '^[a-z0-9_]{3,40}$'),
  metric text not null check (metric in ('hits', 'tasks', 'question_streak', 'challenge_wins')),
  -- For hits only, like in public.tasks.
  min_odds numeric(8, 2) check (min_odds > 1),
  min_goals integer check (min_goals > 0),
  is_comeback boolean not null default false,
  threshold integer not null check (threshold > 0),
  xp integer not null check (xp >= 0),
  -- Offered only while this setting is on.
  requires_setting text references public.app_settings (key),
  sort_order integer not null,
  is_enabled boolean not null default true,
  constraint badges_filters_for_hits check (
    metric = 'hits' or (min_odds is null and min_goals is null and not is_comeback))
);

comment on table public.badges is
  'The set of badges. Never reward stakes or the number of tickets.';

create table public.user_badges (
  user_id uuid not null references auth.users (id) on delete cascade,
  badge_code text not null references public.badges (code),
  earned_at timestamptz not null default now(),
  primary key (user_id, badge_code)
);

alter table public.badges enable row level security;
alter table public.user_badges enable row level security;
revoke all on table public.badges, public.user_badges
  from public, anon, authenticated, service_role;
grant select on table public.badges, public.user_badges to service_role;

create trigger badges_log_change
  after insert or update or delete on public.badges
  for each row execute function public.log_setting_change();

alter table public.xp_ledger
  drop constraint xp_ledger_source_check,
  add constraint xp_ledger_source_check
    check (source in ('task', 'challenge', 'team_match', 'daily_question', 'badge'));

insert into public.badges
  (code, metric, min_odds, min_goals, is_comeback, threshold, xp, requires_setting, sort_order)
values
  ('first_hit', 'hits', null, null, false, 1, 20, null, 1),
  ('hits_25', 'hits', null, null, false, 25, 50, null, 2),
  ('hits_100', 'hits', null, null, false, 100, 150, null, 3),
  ('long_odds', 'hits', 3, null, false, 3, 50, null, 4),
  ('goal_feast', 'hits', null, 4, false, 3, 50, null, 5),
  ('comeback', 'hits', null, null, true, 3, 70, 'match_data_enabled', 6),
  ('tasks_10', 'tasks', null, null, false, 10, 50, null, 7),
  ('tasks_50', 'tasks', null, null, false, 50, 150, null, 8),
  ('streak_3', 'question_streak', null, null, false, 3, 30, 'daily_question_enabled', 9),
  ('streak_7', 'question_streak', null, null, false, 7, 70, 'daily_question_enabled', 10),
  ('streak_15', 'question_streak', null, null, false, 15, 150, 'daily_question_enabled', 11),
  ('challenge_wins_5', 'challenge_wins', null, null, false, 5, 70, null, 12);

-- How far a user has got, from everything they have done so far.
create function public.badge_progress(p_badge public.badges, p_user_id uuid)
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select case p_badge.metric
    -- The same rules as for tasks, without a period.
    when 'hits' then coalesce((
      select p.progress
        from public.task_progress(
          jsonb_populate_record(null::public.tasks, to_jsonb(p_badge)),
          '-infinity', 'infinity', p_user_id) p), 0)
    when 'tasks' then (
      select count(*) from public.xp_ledger x
       where x.user_id = p_user_id and x.source = 'task')
    when 'challenge_wins' then (
      select count(*)
        from public.challenge_participants p
        join public.challenges c on c.id = p.challenge_id and c.winner_side = p.side
       where p.user_id = p_user_id)
    -- The longest one ever: right answers between two wrong ones.
    when 'question_streak' then (
      select coalesce(max(s.length), 0)
        from (
          select count(*) filter (where r.is_right) as length
            from (
              select a.answer = q.correct_answer as is_right,
                     count(*) filter (where a.answer <> q.correct_answer)
                       over (order by q.day) as part
                from public.daily_question_answers a
                join public.daily_questions q
                  on q.id = a.question_id and q.status = 'settled'
               where a.user_id = p_user_id
            ) r
           group by r.part
        ) s)
  end;
$$;

-- Gives the badges reached by a user, or by everyone something was decided for
-- lately. Repeatable: a badge is given once and never taken back.
create function public.award_badges(p_user_id uuid default null)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  if public.app_setting('badges_enabled') <> 1 then
    return 0;
  end if;

  with candidates as (
    select p_user_id as user_id where p_user_id is not null
    union
    select x.user_id from public.xp_ledger x
     where p_user_id is null and x.created_at > now() - interval '1 day'
    union
    select k.user_id from public.tickets k
      join public.ticket_tips t on t.ticket_id = k.id
     where p_user_id is null and t.status = 'won'
       and t.original_kickoff_at > now() - make_interval(
             hours => public.app_setting('postponed_wait_hours') + 24)
  ), earned as (
    insert into public.user_badges (user_id, badge_code)
    select c.user_id, b.code
      from candidates c
      cross join public.badges b
     where b.is_enabled
       and (b.requires_setting is null or public.app_setting(b.requires_setting) = 1)
       and not exists (select 1 from public.user_badges u
                        where u.user_id = c.user_id and u.badge_code = b.code)
       and public.badge_progress(b, c.user_id) >= b.threshold
     -- Always in the same order, so that parallel runs cannot block each other.
     order by c.user_id, b.code
    on conflict do nothing
    returning user_badges.user_id, user_badges.badge_code
  ), credited as (
    insert into public.xp_ledger (user_id, source, reference_id, amount)
    select e.user_id, 'badge', b.code, b.xp
      from earned e join public.badges b on b.code = e.badge_code
     where b.xp > 0
     order by e.user_id, b.code
    on conflict do nothing
  )
  insert into public.user_events (user_id, type, code, amount)
  select e.user_id, 'badge_earned', b.code, b.xp
    from earned e join public.badges b on b.code = e.badge_code
   order by b.sort_order;
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

-- The user's own badges with the way to the missing ones. Of others only the
-- earned ones, and null when they hide their statistics.
create function public.get_badges(p_user_id uuid default null)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_viewer uuid := auth.uid();
  v_id uuid := coalesce(p_user_id, v_viewer);
begin
  if v_viewer is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.app_setting('badges_enabled') <> 1
     or public.get_profile(v_id) ->> 'level' is null then
    return null;
  end if;
  if v_id = v_viewer then
    perform public.award_badges(v_id);
  end if;

  return (
    select coalesce(jsonb_agg(
             jsonb_build_object(
               'code', b.code,
               'threshold', b.threshold,
               'xp', b.xp,
               'earned_at', u.earned_at,
               'progress', case when u.earned_at is null
                 then least(public.badge_progress(b, v_id), b.threshold)
                 else b.threshold end)
             order by b.sort_order, b.code), '[]'::jsonb)
      from public.badges b
      left join public.user_badges u on u.badge_code = b.code and u.user_id = v_id
     where u.earned_at is not null
        or (v_id = v_viewer and b.is_enabled
            and (b.requires_setting is null or public.app_setting(b.requires_setting) = 1)));
end;
$$;

revoke all on function
  public.badge_progress(public.badges, uuid),
  public.award_badges(uuid),
  public.get_badges(uuid)
  from public, anon, authenticated, service_role;
grant execute on function public.get_badges(uuid) to authenticated;

-- A minute after the tasks.
select cron.schedule('award-badges', '4-59/5 * * * *', 'select public.award_badges()');
