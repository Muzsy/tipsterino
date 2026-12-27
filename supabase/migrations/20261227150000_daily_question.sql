-- Daily question: one question a day about a match, the same for everyone. Right
-- answers in a row make a streak. Also new weekly tasks built on match details.
-- Contract is verified by supabase/sql_checks/daily_question_checks.sql.
-- See docs/core_logic/daily_question.md.
--
-- Switched off at first. There is no stake; the reward is XP.

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('daily_question_enabled', 0, 0, 1, 'Napi kérdés (0 = ki, 1 = be)'),
  ('daily_question_xp', 10, 0, 1000, 'Napi kérdés: a helyes válasz XP-je');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
create table public.daily_questions (
  id bigint generated always as identity primary key,
  -- The day in Hungary.
  day date not null unique,
  fixture_id bigint not null references public.fixtures (id),
  -- Only a code: the app has the question in every language.
  kind text not null check (kind in (
    'first_half_goal', 'both_score', 'three_goals',
    'more_shots_on', 'more_corners', 'ten_corners')),
  -- The kickoff known when the question was asked.
  closes_at timestamptz not null,
  status text not null default 'open' check (status in ('open', 'settled', 'void')),
  correct_answer text,
  settled_at timestamptz,
  constraint daily_questions_answer_when_settled
    check ((status = 'settled') = (correct_answer is not null)),
  constraint daily_questions_settled_at_when_closed
    check ((status = 'open') = (settled_at is null))
);

comment on table public.daily_questions is
  'One question a day about a match. Void when the match gives no answer.';

create index daily_questions_open_idx on public.daily_questions (closes_at) where status = 'open';
create index daily_questions_fixture_idx on public.daily_questions (fixture_id);

create table public.daily_question_answers (
  question_id bigint not null references public.daily_questions (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  answer text not null,
  answered_at timestamptz not null default now(),
  primary key (question_id, user_id)
);

create index daily_question_answers_user_idx on public.daily_question_answers (user_id, question_id);

alter table public.daily_questions enable row level security;
alter table public.daily_question_answers enable row level security;
revoke all on table public.daily_questions, public.daily_question_answers
  from public, anon, authenticated, service_role;
grant select on table public.daily_questions, public.daily_question_answers to service_role;

alter table public.xp_ledger
  drop constraint xp_ledger_source_check,
  add constraint xp_ledger_source_check
    check (source in ('task', 'challenge', 'team_match', 'daily_question'));

-- ---------------------------------------------------------------------------
-- Rules
-- ---------------------------------------------------------------------------
create function public.daily_question_options(p_kind text)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select case when p_kind in ('more_shots_on', 'more_corners')
              then array['home', 'draw', 'away'] else array['yes', 'no'] end;
$$;

-- The right answer, or null while (or if) the match does not tell. Goals are of
-- regular time. The statistics would include extra time, so they decide only
-- after a match without it.
create function public.daily_question_result(p_kind text, p_fixture_id bigint)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  with facts as (
    select case p_kind
             when 'first_half_goal' then d.halftime_home + d.halftime_away > 0
             when 'both_score' then f.home_goals > 0 and f.away_goals > 0
             when 'three_goals' then f.home_goals + f.away_goals >= 3
             when 'ten_corners' then s.home_corners + s.away_corners >= 10
           end as is_true,
           case p_kind
             when 'more_shots_on' then sign(s.home_shots_on - s.away_shots_on)
             when 'more_corners' then sign(s.home_corners - s.away_corners)
           end as side
      from public.fixtures f
      left join public.fixture_details d
        on d.fixture_id = f.id and d.status in ('FT', 'AET', 'PEN')
      left join lateral (
        select (d.statistics #>> '{home,shots_on}')::numeric as home_shots_on,
               (d.statistics #>> '{away,shots_on}')::numeric as away_shots_on,
               (d.statistics #>> '{home,corners}')::numeric as home_corners,
               (d.statistics #>> '{away,corners}')::numeric as away_corners
      ) s on f.status = 'FT'
     where f.id = p_fixture_id
       and f.status in ('FT', 'AET', 'PEN')
       and f.home_goals is not null
  )
  select case when is_true then 'yes'
              when not is_true then 'no'
              when side > 0 then 'home'
              when side = 0 then 'draw'
              when side < 0 then 'away' end
    from facts;
$$;

-- Asks today's question once there is a match for it. Leagues first in the match
-- list come first, then the later kickoff, so that there is time to answer.
create function public.open_daily_question(p_now timestamptz default now())
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_day record;
  v_fixture record;
begin
  if public.app_setting('daily_question_enabled') <> 1 then
    return;
  end if;
  select * into v_day from public.period_bounds('day', p_now);

  select f.id, f.kickoff_at, x.halftime_known, x.statistics_known into v_fixture
    from public.fixtures f
    join public.leagues l on l.id = f.league_id and l.is_enabled
    -- Whether the source has lately had such details of the league.
    cross join lateral (
      select coalesce(bool_or(d.halftime_home is not null), false) as halftime_known,
             coalesce(bool_or(d.statistics is not null), false) as statistics_known
        from public.fixture_details d
        join public.fixtures g on g.id = d.fixture_id
       where public.app_setting('match_data_enabled') = 1
         and g.league_id = f.league_id
         and g.kickoff_at > p_now - interval '60 days'
    ) x
   where f.status = 'NS'
     and f.kickoff_at > p_now + interval '1 hour'
     and f.kickoff_at < v_day.ends_at
     and not exists (
       select 1 from public.daily_questions q
        where q.day = (v_day.starts_at at time zone 'Europe/Budapest')::date)
   order by l.sort_order, f.kickoff_at desc, f.id
   limit 1;
  if not found then
    return;
  end if;

  -- The kind not asked for the longest time.
  insert into public.daily_questions (day, fixture_id, kind, closes_at)
  select (v_day.starts_at at time zone 'Europe/Budapest')::date, v_fixture.id, k.kind,
         v_fixture.kickoff_at
    from (values ('both_score', true), ('three_goals', true),
                 ('first_half_goal', v_fixture.halftime_known),
                 ('more_shots_on', v_fixture.statistics_known),
                 ('more_corners', v_fixture.statistics_known),
                 ('ten_corners', v_fixture.statistics_known)) as k (kind, is_known)
   where k.is_known
   order by (select max(q.day) from public.daily_questions q where q.kind = k.kind) nulls first,
            md5(k.kind || v_fixture.id::text)
   limit 1
  on conflict (day) do nothing;
end;
$$;

-- Closes the questions whose match is over and credits the XP. Safe to repeat.
create function public.settle_daily_questions()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_question record;
  v_answer text;
  v_xp integer := public.app_setting('daily_question_xp');
  v_count integer := 0;
begin
  for v_question in
    select q.id, q.kind, q.closes_at, q.fixture_id, f.status as fixture_status
      from public.daily_questions q
      join public.fixtures f on f.id = q.fixture_id
     where q.status = 'open' and q.closes_at <= now()
     order by q.id
       for update of q skip locked
  loop
    v_answer := public.daily_question_result(v_question.kind, v_question.fixture_id);
    if v_answer is not null then
      update public.daily_questions
         set status = 'settled', correct_answer = v_answer, settled_at = now()
       where id = v_question.id;
      if v_xp > 0 then
        insert into public.xp_ledger (user_id, source, reference_id, amount)
        select a.user_id, 'daily_question', v_question.id::text, v_xp
          from public.daily_question_answers a
         where a.question_id = v_question.id and a.answer = v_answer
         order by a.user_id
        on conflict do nothing;
      end if;
      v_count := v_count + 1;
    elsif v_question.fixture_status in ('PST', 'CANC', 'ABD', 'AWD', 'WO')
          or v_question.closes_at <= now() - interval '36 hours' then
      update public.daily_questions
         set status = 'void', settled_at = now()
       where id = v_question.id;
      v_count := v_count + 1;
    end if;
  end loop;
  return v_count;
end;
$$;

-- Right answers since the last wrong one. A day without an answer does not end the
-- streak, so nobody has to come back every day to keep it.
create function public.daily_question_streak(p_user_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  with answers as (
    select q.day, a.answer = q.correct_answer as is_right
      from public.daily_question_answers a
      join public.daily_questions q on q.id = a.question_id and q.status = 'settled'
     where a.user_id = p_user_id
  )
  select count(*)::integer
    from answers
   where day > coalesce((select max(day) from answers where not is_right), '-infinity');
$$;

-- ---------------------------------------------------------------------------
-- For the app
-- ---------------------------------------------------------------------------
create function public.daily_question_to_json(p_question public.daily_questions, p_user_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
           'id', p_question.id,
           'kind', p_question.kind,
           'options', to_jsonb(public.daily_question_options(p_question.kind)),
           'fixture_id', f.id,
           'home_team', f.home_team,
           'away_team', f.away_team,
           -- The match can also be brought forward.
           'closes_at', least(p_question.closes_at, f.kickoff_at),
           'status', p_question.status,
           'correct_answer', p_question.correct_answer,
           'my_answer', (select a.answer from public.daily_question_answers a
                          where a.question_id = p_question.id and a.user_id = p_user_id))
    from public.fixtures f
   where f.id = p_question.fixture_id;
$$;

-- Today's question, the last one the caller answered before it, and the streaks
-- of the caller and of friends whose statistics are visible.
create function public.get_daily_question()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_today date := (now() at time zone 'Europe/Budapest')::date;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.app_setting('daily_question_enabled') <> 1 then
    return null;
  end if;
  perform public.open_daily_question();

  return jsonb_build_object(
    'xp', public.app_setting('daily_question_xp'),
    'streak', public.daily_question_streak(v_user_id),
    'question', (
      select public.daily_question_to_json(q, v_user_id)
        from public.daily_questions q where q.day = v_today),
    'previous', (
      select public.daily_question_to_json(q, v_user_id)
        from public.daily_questions q
        join public.daily_question_answers a on a.question_id = q.id and a.user_id = v_user_id
       where q.day between v_today - 3 and v_today - 1
       order by q.day desc
       limit 1),
    'friends', (
      select coalesce(jsonb_agg(
               jsonb_build_object('id', s.id, 'nickname', s.nickname,
                                  'avatar_key', s.avatar_key, 'streak', s.streak)
               order by s.streak desc, s.nickname, s.id), '[]'::jsonb)
        from (
          select p.id, p.nickname, p.avatar_key, n.streak
            from public.friends f
            join public.public_profiles p
              on p.id = case when f.user_id = v_user_id then f.friend_id else f.user_id end
            left join public.profile_visibility v on v.user_id = p.id
            cross join lateral (select public.daily_question_streak(p.id) as streak) n
           where f.status = 'accepted' and v_user_id in (f.user_id, f.friend_id)
             and coalesce(v.stats, 'everyone') in ('everyone', 'friends')
             and n.streak > 0
           order by n.streak desc, p.nickname, p.id
           limit 5
        ) s)
  );
end;
$$;

-- Gives or changes the caller's answer until the kickoff.
create function public.answer_daily_question(p_question_id bigint, p_answer text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_question record;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  -- The lock makes settling wait for the answer.
  select q.kind, q.status, least(q.closes_at, f.kickoff_at) as closes_at, f.status as fixture_status
    into v_question
    from public.daily_questions q
    join public.fixtures f on f.id = q.fixture_id
   where q.id = p_question_id
     and public.app_setting('daily_question_enabled') = 1
     for share of q;
  if not found then
    raise exception 'question_not_found' using errcode = 'P0002';
  end if;
  if p_answer is null
     or p_answer <> all (public.daily_question_options(v_question.kind)) then
    raise exception 'invalid_answer' using errcode = '22023';
  end if;
  if v_question.status <> 'open' or v_question.fixture_status <> 'NS'
     or clock_timestamp() >= v_question.closes_at then
    raise exception 'question_closed' using errcode = 'P0001';
  end if;

  insert into public.daily_question_answers (question_id, user_id, answer)
  values (p_question_id, v_user_id, p_answer)
  on conflict (question_id, user_id) do update
    set answer = excluded.answer, answered_at = now();
  return public.get_daily_question();
end;
$$;

-- ---------------------------------------------------------------------------
-- New tasks
-- ---------------------------------------------------------------------------
alter table public.tasks
  add column min_goals integer check (min_goals > 0),
  add column is_comeback boolean not null default false,
  add column requires_setting text references public.app_settings (key),
  drop constraint tasks_metric_check,
  add constraint tasks_metric_check check (metric in
    ('ticket_leagues', 'matches', 'leagues', 'active_days', 'hits', 'challenges',
     'question_answers', 'question_hits')),
  add constraint tasks_match_filter_only_for_hits
    check (metric = 'hits' or (min_goals is null and not is_comeback));

comment on column public.tasks.metric is
  'ticket_leagues: leagues on one ticket. matches, leagues: different ones on submitted tickets. active_days: days with a ticket. hits: matches of the period with a won tip. challenges: started or accepted ones. question_answers, question_hits: answered and rightly answered daily questions.';
comment on column public.tasks.min_goals is
  'Only hits of matches with at least this many goals in regular time.';
comment on column public.tasks.is_comeback is
  'Only hits of matches that the leader at half-time did not win.';
comment on column public.tasks.requires_setting is
  'The task is offered only while this switch is on.';

insert into public.tasks
  (code, period, metric, target, xp, min_goals, is_comeback, requires_setting, title_hu, title_en) values
  ('weekly_goal_feast', 'week', 'hits', 1, 60, 4, false, 'match_data_enabled',
   'Találj el egy meccset, amelyen legalább négy gól esik', 'Get a match with at least four goals right'),
  ('weekly_comeback', 'week', 'hits', 1, 70, null, true, 'match_data_enabled',
   'Találj el egy meccset, amelyet nem a félidőben vezető csapat nyer meg',
   'Get a match right that the half-time leader does not win'),
  ('weekly_question_answers', 'week', 'question_answers', 4, 40, null, false, 'daily_question_enabled',
   'Válaszolj négy napi kérdésre a héten', 'Answer four daily questions this week'),
  ('weekly_question_hits', 'week', 'question_hits', 3, 50, null, false, 'daily_question_enabled',
   'Válaszolj helyesen három napi kérdésre a héten', 'Get three daily questions right this week');

create or replace function public.open_task_rounds()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_period text;
  v_bounds record;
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

    insert into public.task_rounds (task_code, starts_at, ends_at)
    select t.code, v_bounds.starts_at, v_bounds.ends_at
      from public.tasks t
     where t.period = v_period
       and t.is_enabled
       and (t.requires_setting is null or public.app_setting(t.requires_setting) = 1)
       -- Without a match in the period nothing could be hit.
       and (t.metric <> 'hits' or exists (
         select 1
           from public.fixtures f
           join public.leagues l on l.id = f.league_id and l.is_enabled
          where f.status = 'NS' and f.kickoff_at > now() and f.kickoff_at < v_bounds.ends_at))
     order by (select max(r.starts_at) from public.task_rounds r where r.task_code = t.code)
                nulls first,
              md5(t.code || v_bounds.starts_at::text)
     limit public.app_setting(case v_period when 'day' then 'tasks_per_day' else 'tasks_per_week' end);
  end loop;
end;
$$;

create or replace function public.task_progress(
  p_task public.tasks,
  p_starts_at timestamptz,
  p_ends_at timestamptz,
  p_user_id uuid default null
)
returns table (user_id uuid, progress bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if p_task.metric = 'hits' then
    return query
      select m.user_id, count(*)
        from (
          select k.user_id
            from public.ticket_tips t
            join public.tickets k on k.id = t.ticket_id
            join public.fixtures f on f.id = t.fixture_id
            left join public.fixture_details d on d.fixture_id = f.id
           where t.original_kickoff_at >= p_starts_at and t.original_kickoff_at < p_ends_at
             and (p_user_id is null or k.user_id = p_user_id)
             and (p_task.min_goals is null or f.home_goals + f.away_goals >= p_task.min_goals)
             -- The leader at half-time did not win.
             and (p_task.is_comeback is not true
                  or (d.halftime_home <> d.halftime_away
                      and sign(d.halftime_home - d.halftime_away)
                            <> sign(f.home_goals - f.away_goals)))
           group by k.user_id, t.fixture_id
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
  elsif p_task.metric = 'challenges' then
    return query
      select c.user_id, count(*)
        from public.challenge_participants c
       where c.joined_at >= p_starts_at and c.joined_at < p_ends_at
         and (p_user_id is null or c.user_id = p_user_id)
       group by c.user_id;
  else
    return query
      with tips as (
        select k.user_id, k.id as ticket_id, k.created_at, f.id as fixture_id, f.league_id
          from public.tickets k
          join public.ticket_tips t on t.ticket_id = k.id
          join public.fixtures f on f.id = t.fixture_id
         where k.created_at >= p_starts_at and k.created_at < p_ends_at
           and (p_user_id is null or k.user_id = p_user_id)
           and (p_task.outcome is null or t.outcome = p_task.outcome)
           and (p_task.min_odds is null or t.odds >= p_task.min_odds)
      ), counted as (
        select s.user_id,
               count(distinct case p_task.metric
                 when 'active_days'
                   then (s.created_at at time zone 'Europe/Budapest')::date::text
                 when 'matches' then s.fixture_id::text
                 else s.league_id::text
               end) as n
          from tips s
         -- The best ticket counts, not all of them together.
         group by s.user_id, case when p_task.metric = 'ticket_leagues' then s.ticket_id end
      )
      select c.user_id, max(c.n) from counted c group by c.user_id;
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Privileges and schedule
-- ---------------------------------------------------------------------------
revoke all on function
  public.daily_question_options(text),
  public.daily_question_result(text, bigint),
  public.open_daily_question(timestamptz),
  public.settle_daily_questions(),
  public.daily_question_streak(uuid),
  public.daily_question_to_json(public.daily_questions, uuid),
  public.get_daily_question(),
  public.answer_daily_question(bigint, text)
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_daily_question(),
  public.answer_daily_question(bigint, text)
  to authenticated;

select cron.schedule('open-daily-question', '5 * * * *', 'select public.open_daily_question()');
-- Right after the tickets, so that the tasks a minute later already see it.
select cron.schedule('settle-daily-questions', '2-59/5 * * * *', 'select public.settle_daily_questions()');
