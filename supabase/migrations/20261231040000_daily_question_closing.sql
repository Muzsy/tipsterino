-- A task about the daily question says when the question closes: it looked possible
-- until midnight, although the match had started. And the question is about an evening
-- match when there is one, so that there is time to answer.
-- Contract is verified by supabase/sql_checks/daily_question_checks.sql.
-- See docs/core_logic/daily_question.md.

-- Until when the user can do something for today's question. In the past when it is too
-- late, null when there is no question or the given answer waits for the result.
create function public.daily_question_closes_at(p_user_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select case
           when q.status = 'open' and exists (
             select 1 from public.daily_question_answers a
              where a.question_id = q.id and a.user_id = p_user_id) then null
           -- Not to be answered either when the match is put off.
           when q.status <> 'open' or f.status <> 'NS'
             then least(q.closes_at, f.kickoff_at, now())
           else least(q.closes_at, f.kickoff_at)
         end
    from public.daily_questions q
    join public.fixtures f on f.id = q.fixture_id
   where q.day = (now() at time zone 'Europe/Budapest')::date;
$$;

revoke all on function public.daily_question_closes_at(uuid)
  from public, anon, authenticated, service_role;

-- The same as before, with an evening match first. Without one the latest is chosen.
create or replace function public.open_daily_question(p_now timestamptz default now())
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

  select f.id, f.league_id, f.kickoff_at into v_fixture
    from public.fixtures f
    join public.leagues l on l.id = f.league_id and l.is_enabled
    cross join lateral (
      select (f.kickoff_at at time zone 'Europe/Budapest')::time >= '18:00' as is_evening) e
   where f.status = 'NS'
     and f.kickoff_at > p_now + interval '1 hour'
     and f.kickoff_at < v_day.ends_at
     and not exists (
       select 1 from public.daily_questions q
        where q.day = (v_day.starts_at at time zone 'Europe/Budapest')::date)
   order by e.is_evening desc, case when e.is_evening then l.sort_order end,
            f.kickoff_at desc, l.sort_order, f.id
   limit 1;
  if not found then
    return;
  end if;

  -- The kind not asked for the longest time.
  insert into public.daily_questions (day, fixture_id, kind, closes_at)
  select (v_day.starts_at at time zone 'Europe/Budapest')::date, v_fixture.id, k.kind,
         v_fixture.kickoff_at
    from public.question_kinds(v_fixture.league_id, p_now) as k (kind)
   order by (select max(q.day) from public.daily_questions q where q.kind = k.kind) nulls first,
            md5(k.kind || v_fixture.id::text)
   limit 1
  on conflict (day) do nothing;
end;
$$;

-- The same as before, with the closing of the question.
create or replace function public.first_steps_to_json(p_user_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select case
           when bool_and(x.id is not null)
             or exists (select 1 from public.first_steps_hidden h where h.user_id = p_user_id)
             then '[]'::jsonb
           else coalesce(jsonb_agg(
             jsonb_build_object('code', s.code, 'title_hu', s.title_hu, 'title_en', s.title_en,
                                'xp', s.xp, 'completed', x.id is not null,
                                'closes_at', case when s.code = 'daily_question'
                                                  then public.daily_question_closes_at(p_user_id) end)
             order by s.sort_order), '[]'::jsonb)
         end
    from public.open_first_steps(p_user_id) s
    left join public.xp_ledger x
      on x.user_id = p_user_id and x.source = 'first_step' and x.reference_id = s.code;
$$;

-- The same as before, with the closing of the question.
create or replace function public.get_tasks()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_xp bigint;
  v_level integer;
  v_tasks jsonb;
  v_question_closes_at timestamptz;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;

  -- So that a ticket submitted just now shows at once.
  perform public.open_task_rounds();
  perform public.award_tasks(v_user_id);
  perform public.award_first_steps(v_user_id);

  v_xp := public.total_xp(v_user_id);
  v_level := public.xp_level(v_xp);
  v_question_closes_at := public.daily_question_closes_at(v_user_id);

  select coalesce(jsonb_agg(
           jsonb_build_object(
             'id', r.id,
             'period', t.period,
             'metric', t.metric,
             'is_shared', t.is_shared,
             'title_hu', t.title_hu,
             'title_en', t.title_en,
             'progress', case when x.id is null then least(coalesce(p.progress, 0), t.target)
                              else t.target end,
             'target', t.target,
             'xp', coalesce(x.amount, t.xp),
             'completed', x.id is not null,
             'ends_at', r.ends_at,
             'closes_at', case when t.period = 'day' and t.metric in ('question_answers', 'question_hits')
                               then v_question_closes_at end
           )
           order by t.period, r.id
         ), '[]'::jsonb)
    into v_tasks
    from public.task_rounds r
    join public.tasks t on t.code = r.task_code and t.is_enabled
    left join lateral public.task_progress(t, r.starts_at, r.ends_at, v_user_id) p on true
    left join public.xp_ledger x
      on x.user_id = v_user_id and x.source = 'task' and x.reference_id = r.id::text
   where r.starts_at <= now() and r.ends_at > now();

  return jsonb_build_object(
    'xp', v_xp,
    'level', v_level,
    'level_xp', public.xp_for_level(v_level),
    'next_level_xp', public.xp_for_level(v_level + 1),
    'tasks', v_tasks,
    'first_steps', public.first_steps_to_json(v_user_id)
  );
end;
$$;
