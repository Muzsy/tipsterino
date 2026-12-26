-- XP, levels, daily and weekly tasks.
-- Contract is verified by supabase/sql_checks/xp_and_tasks_checks.sql.
-- See docs/core_logic/xp_and_tasks.md.
--
-- XP is separate from TippCoin: it cannot be spent, and it does not count on the
-- leaderboard. Clients only read it, through get_tasks() and get_profile().

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('tasks_per_day', 3, 0, 20, 'Napi feladatok száma'),
  ('tasks_per_week', 3, 0, 20, 'Heti feladatok száma'),
  ('xp_level_step', 100, 1, 100000, 'Szintek: ennyivel kell több XP minden következő szinthez');

-- ---------------------------------------------------------------------------
-- XP ledger
-- ---------------------------------------------------------------------------
create table public.xp_ledger (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  source text not null check (source in ('task')),
  -- What the XP was given for: the id of the task round.
  reference_id text not null check (btrim(reference_id) <> ''),
  amount integer not null check (amount > 0),
  created_at timestamptz not null default now(),
  constraint xp_ledger_reference_unique unique (user_id, source, reference_id)
);

comment on table public.xp_ledger is
  'One row per XP credit. The unique reference makes sure that nothing is credited twice.';

create index xp_ledger_user_created_idx on public.xp_ledger (user_id, created_at);

alter table public.xp_ledger enable row level security;
revoke all on table public.xp_ledger from public, anon, authenticated, service_role;
grant select on table public.xp_ledger to service_role;

-- Rows are final. The only delete allowed is the cascade of an account deletion.
create function public.guard_xp_ledger_rewrite()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'DELETE'
     and not exists (select 1 from auth.users where id = old.user_id) then
    return old;
  end if;
  raise exception 'xp_ledger is append-only' using errcode = 'insufficient_privilege';
end;
$$;

create trigger xp_ledger_append_only
  before update or delete on public.xp_ledger
  for each row execute function public.guard_xp_ledger_rewrite();

create function public.total_xp(p_user_id uuid)
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(sum(amount), 0)::bigint from public.xp_ledger where user_id = p_user_id;
$$;

-- XP needed to reach a level: 0, 100, 300, 600, 1000 ... with a step of 100.
create function public.xp_for_level(p_level integer)
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select public.app_setting('xp_level_step')::bigint * p_level * (p_level - 1) / 2;
$$;

-- The inverse of xp_for_level().
create function public.xp_level(p_xp bigint)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select floor(
    (1 + sqrt(1 + 8 * p_xp::numeric / public.app_setting('xp_level_step'))) / 2)::integer;
$$;

-- ---------------------------------------------------------------------------
-- Tasks
-- ---------------------------------------------------------------------------

-- The offered tasks are data, so a new one needs no app release. Changes apply
-- at once, also to the running rounds.
create table public.tasks (
  code text primary key check (code ~ '^[a-z0-9_]{3,40}$'),
  -- Later also "team", with a common target.
  scope text not null default 'personal' check (scope in ('personal')),
  period text not null check (period in ('day', 'week')),
  metric text not null
    check (metric in ('ticket_leagues', 'matches', 'leagues', 'active_days', 'hits')),
  -- Only tips with this outcome, or at least these odds, count.
  outcome text check (outcome in ('home', 'draw', 'away')),
  min_odds numeric(8, 2),
  target integer not null check (target > 0),
  xp integer not null check (xp > 0),
  title_hu text not null check (btrim(title_hu) <> ''),
  title_en text not null check (btrim(title_en) <> ''),
  is_enabled boolean not null default true
);

comment on table public.tasks is
  'Daily and weekly tasks. Never reward the stake or the number of tickets: that would encourage excessive play.';
comment on column public.tasks.metric is
  'ticket_leagues: leagues on one ticket. matches, leagues: different ones on submitted tickets. active_days: days with a ticket. hits: matches of the period with a won tip.';
comment on column public.tasks.is_enabled is
  'Disabling also hides the running round and stops its XP.';

-- A task offered in one day or week, the same for everyone.
create table public.task_rounds (
  id bigint generated always as identity primary key,
  task_code text not null references public.tasks (code),
  starts_at timestamptz not null,
  ends_at timestamptz not null check (ends_at > starts_at),
  constraint task_rounds_once unique (task_code, starts_at)
);

create index task_rounds_ends_at_idx on public.task_rounds (ends_at);
create index tickets_created_at_idx on public.tickets (created_at);
create index ticket_tips_original_kickoff_at_idx on public.ticket_tips (original_kickoff_at);

alter table public.tasks enable row level security;
alter table public.task_rounds enable row level security;
revoke all on table public.tasks, public.task_rounds
  from public, anon, authenticated, service_role;
grant select on table public.tasks, public.task_rounds to service_role;

create trigger tasks_log_change
  after insert or update or delete on public.tasks
  for each row execute function public.log_setting_change();

insert into public.tasks
  (code, period, metric, outcome, min_odds, target, xp, title_hu, title_en) values
  ('daily_ticket_leagues', 'day', 'ticket_leagues', null, null, 3, 20,
   'Adj le egy szelvényt három különböző bajnokságból', 'Submit a ticket with matches from three leagues'),
  ('daily_matches', 'day', 'matches', null, null, 3, 15,
   'Tippelj három különböző meccsre', 'Tip on three different matches'),
  ('daily_draw_tip', 'day', 'matches', 'draw', null, 1, 15,
   'Tippelj egy döntetlenre', 'Tip on a draw'),
  ('daily_hit', 'day', 'hits', null, null, 1, 20,
   'Találj el egy mai meccset', 'Get one of today''s matches right'),
  ('daily_away_hit', 'day', 'hits', 'away', null, 1, 30,
   'Találj el egy mai vendéggyőzelmet', 'Get an away win right today'),
  ('weekly_hits', 'week', 'hits', null, null, 5, 60,
   'Találj el öt meccset a héten', 'Get five matches right this week'),
  ('weekly_draw_hit', 'week', 'hits', 'draw', null, 1, 60,
   'Találj el egy döntetlent a héten', 'Get a draw right this week'),
  ('weekly_long_odds_hit', 'week', 'hits', null, 3, 1, 70,
   'Találj el egy legalább 3,00-s oddsú tippet a héten', 'Get a tip with odds of at least 3.00 right this week'),
  ('weekly_leagues', 'week', 'leagues', null, null, 4, 50,
   'Tippelj négy különböző bajnokságra a héten', 'Tip on four different leagues this week'),
  ('weekly_active_days', 'week', 'active_days', null, null, 3, 50,
   'Tippelj három különböző napon a héten', 'Tip on three different days this week');

-- Opens the rounds of the current day and week. The tasks not offered for the
-- longest time come first. Safe to repeat: a period that has rounds is left alone.
create function public.open_task_rounds()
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

-- How far the users are in a round; of one user, or of everyone who has started.
-- Counted from the tickets each time, so it cannot drift and is safe to repeat.
--
-- A hit belongs to the period of the kickoff known at submission, also when the
-- result arrives later. A match on which the user tipped more than one outcome
-- is not a hit: covering every outcome would always succeed.
create function public.task_progress(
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
           where t.original_kickoff_at >= p_starts_at and t.original_kickoff_at < p_ends_at
             and (p_user_id is null or k.user_id = p_user_id)
           group by k.user_id, t.fixture_id
          having count(distinct t.outcome) = 1
             and bool_or(t.status = 'won'
                         and (p_task.outcome is null or t.outcome = p_task.outcome)
                         and (p_task.min_odds is null or t.odds >= p_task.min_odds))
        ) m
       group by m.user_id;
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

-- Credits the XP of the completed rounds, with one notification each. Runs
-- after every settlement for everyone, and for one user when the tasks are read.
-- An ended round is followed until its last postponed match is decided.
-- Returns the number of credits.
create function public.award_tasks(p_user_id uuid default null)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_round record;
  v_task public.tasks;
  v_count integer;
  v_total integer := 0;
begin
  -- Always in the same order, so that parallel runs cannot block each other.
  for v_round in
    select r.id, r.task_code, r.starts_at, r.ends_at
      from public.task_rounds r
     where r.ends_at > now() - make_interval(
             hours => public.app_setting('postponed_wait_hours') + 24)
     order by r.id
  loop
    select * into strict v_task from public.tasks where code = v_round.task_code;
    continue when not v_task.is_enabled;

    with credited as (
      insert into public.xp_ledger (user_id, source, reference_id, amount)
      select p.user_id, 'task', v_round.id::text, v_task.xp
        from public.task_progress(v_task, v_round.starts_at, v_round.ends_at, p_user_id) p
       where p.progress >= v_task.target
       order by p.user_id
      on conflict do nothing
      returning xp_ledger.user_id
    )
    insert into public.user_events (user_id, type, code, amount, payload)
    select c.user_id, 'task_completed', v_task.code, v_task.xp,
           jsonb_build_object('title_hu', v_task.title_hu, 'title_en', v_task.title_en)
      from credited c;
    get diagnostics v_count = row_count;
    v_total := v_total + v_count;
  end loop;
  return v_total;
end;
$$;

-- The caller's XP and level, and the tasks of the current day and week.
create function public.get_tasks()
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
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;

  -- So that a ticket submitted just now shows at once.
  perform public.open_task_rounds();
  perform public.award_tasks(v_user_id);

  v_xp := public.total_xp(v_user_id);
  v_level := public.xp_level(v_xp);

  select coalesce(jsonb_agg(
           jsonb_build_object(
             'id', r.id,
             'period', t.period,
             'title_hu', t.title_hu,
             'title_en', t.title_en,
             'progress', case when x.id is null then least(coalesce(p.progress, 0), t.target)
                              else t.target end,
             'target', t.target,
             'xp', coalesce(x.amount, t.xp),
             'completed', x.id is not null,
             'ends_at', r.ends_at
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
    'tasks', v_tasks
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- The profile also shows the level, to those who see the statistics
-- ---------------------------------------------------------------------------
create or replace function public.get_profile(p_user_id uuid default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_viewer uuid := auth.uid();
  v_id uuid := coalesce(p_user_id, v_viewer);
  v_profile record;
  v_friend public.friends;
  v_relation text := 'none';
  v_audience text;
  v_shows_stats boolean;
begin
  if v_viewer is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;

  -- The view leaves out blocked pairs.
  select p.id, p.nickname, p.avatar_key into v_profile
    from public.public_profiles p where p.id = v_id;
  if not found then
    return null;
  end if;

  if v_id = v_viewer then
    v_relation := 'self';
  else
    select f.* into v_friend
      from public.friends f
     where (f.user_id = v_viewer and f.friend_id = v_id)
        or (f.user_id = v_id and f.friend_id = v_viewer);
    if v_friend.status = 'accepted' then
      v_relation := 'friend';
    elsif v_friend.user_id = v_viewer then
      v_relation := 'request_sent';
    elsif v_friend.status = 'pending' then
      v_relation := 'request_received';
    end if;
  end if;

  select v.stats into v_audience
    from public.profile_visibility v where v.user_id = v_id;
  v_audience := coalesce(v_audience, 'everyone');
  v_shows_stats := v_relation = 'self'
    or v_audience = 'everyone'
    or (v_audience = 'friends' and v_relation = 'friend');

  return jsonb_build_object(
    'id', v_profile.id,
    'nickname', v_profile.nickname,
    'avatar_key', v_profile.avatar_key,
    'relation', v_relation,
    'is_private', v_audience <> 'everyone',
    'stats', case when v_shows_stats then public.ticket_stats(v_id) end,
    'level', case when v_shows_stats then public.xp_level(public.total_xp(v_id)) end
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Privileges and schedule
-- ---------------------------------------------------------------------------
revoke all on function
  public.guard_xp_ledger_rewrite(),
  public.total_xp(uuid),
  public.xp_for_level(integer),
  public.xp_level(bigint),
  public.open_task_rounds(),
  public.task_progress(public.tasks, timestamptz, timestamptz, uuid),
  public.award_tasks(uuid),
  public.get_tasks()
  from public, anon, authenticated, service_role;
grant execute on function public.get_tasks() to authenticated;

-- New rounds open at midnight in Hungary, which is always a full hour in UTC.
select cron.schedule('open-task-rounds', '0 * * * *', 'select public.open_task_rounds()');
-- A minute after each settlement.
select cron.schedule('award-tasks', '3-59/5 * * * *', 'select public.award_tasks()');
