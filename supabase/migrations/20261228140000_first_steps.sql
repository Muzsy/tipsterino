-- First steps: one-time tasks that lead a new player through the game.
-- Contract is verified by supabase/sql_checks/first_steps_checks.sql.
-- See docs/core_logic/xp_and_tasks.md.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('first_steps_enabled', 0, 0, 2,
   'Első lépések az új játékosoknak (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true),
  ('first_steps_days', 30, 1, 365,
   'A regisztráció után ennyi napig látszanak az első lépések', false);

alter table public.xp_ledger
  drop constraint xp_ledger_source_check,
  add constraint xp_ledger_source_check
    check (source in ('task', 'challenge', 'team_match', 'daily_question', 'badge', 'machine', 'first_step'));

create table public.first_steps (
  -- What counts as done is in first_step_done().
  code text primary key check (code in ('ticket', 'daily_question', 'friend', 'challenge', 'push')),
  sort_order integer not null,
  xp integer not null check (xp > 0),
  requires_setting text references public.app_settings (key),
  title_hu text not null check (btrim(title_hu) <> ''),
  title_en text not null check (btrim(title_en) <> '')
);
comment on table public.first_steps is
  'One-time tasks of new players. Never reward the stake or the number of tickets.';

-- Players who do not want to see them.
create table public.first_steps_hidden (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  hidden_at timestamptz not null default now()
);

alter table public.first_steps enable row level security;
alter table public.first_steps_hidden enable row level security;
revoke all on table public.first_steps, public.first_steps_hidden
  from public, anon, authenticated, service_role;

create trigger first_steps_log_change
  after insert or update or delete on public.first_steps
  for each row execute function public.log_setting_change();

insert into public.first_steps (code, sort_order, xp, requires_setting, title_hu, title_en) values
  ('ticket', 1, 20, null, 'Add le az első szelvényedet', 'Submit your first ticket'),
  ('daily_question', 2, 10, 'daily_question_enabled', 'Válaszolj egy napi kérdésre', 'Answer a daily question'),
  ('friend', 3, 20, null, 'Szerezz egy barátot', 'Make a friend'),
  ('challenge', 4, 20, null, 'Játssz egy kihívást egy barátoddal', 'Play a challenge with a friend'),
  ('push', 5, 10, 'push_enabled', 'Kapcsold be az értesítéseket', 'Turn on notifications');

create function public.first_step_done(p_code text, p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case p_code
    when 'ticket' then exists (
      select 1 from public.tickets k where k.user_id = p_user_id)
    when 'daily_question' then exists (
      select 1 from public.daily_question_answers a where a.user_id = p_user_id)
    when 'friend' then exists (
      select 1 from public.friends f
       where f.status = 'accepted' and p_user_id in (f.user_id, f.friend_id))
    when 'challenge' then exists (
      select 1 from public.challenge_participants c
       where c.user_id = p_user_id and c.joined_at is not null)
    when 'push' then exists (
      select 1 from public.push_subscriptions s where s.user_id = p_user_id)
  end;
$$;

-- The steps a user may do now, empty when they are off or too old a player.
create function public.open_first_steps(p_user_id uuid)
returns setof public.first_steps
language sql
stable
security definer
set search_path = ''
as $$
  select s.*
    from public.first_steps s
   where public.setting_on_for('first_steps_enabled', p_user_id)
     and (s.requires_setting is null or public.setting_on_for(s.requires_setting, p_user_id))
     and exists (
       select 1 from public.profiles p
        where p.id = p_user_id
          and p.created_at > now() - make_interval(days => public.app_setting('first_steps_days')));
$$;

-- Credits what was done, once. The notification is the same as of a task.
create function public.award_first_steps(p_user_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  with credited as (
    insert into public.xp_ledger (user_id, source, reference_id, amount)
    select p_user_id, 'first_step', s.code, s.xp
      from public.open_first_steps(p_user_id) s
     where public.first_step_done(s.code, p_user_id)
     order by s.sort_order
    on conflict do nothing
    returning reference_id
  )
  insert into public.user_events (user_id, type, code, amount, payload)
  select p_user_id, 'task_completed', 'first_' || s.code, s.xp,
         jsonb_build_object('title_hu', s.title_hu, 'title_en', s.title_en)
    from credited c join public.first_steps s on s.code = c.reference_id
   order by s.sort_order;
$$;

-- Empty when everything is done, or the player has hidden them.
create function public.first_steps_to_json(p_user_id uuid)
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
                                'xp', s.xp, 'completed', x.id is not null)
             order by s.sort_order), '[]'::jsonb)
         end
    from public.open_first_steps(p_user_id) s
    left join public.xp_ledger x
      on x.user_id = p_user_id and x.source = 'first_step' and x.reference_id = s.code;
$$;

create function public.hide_first_steps()
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.first_steps_hidden (user_id)
  select auth.uid() where auth.uid() is not null
  on conflict do nothing;
$$;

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
    'tasks', v_tasks,
    'first_steps', public.first_steps_to_json(v_user_id)
  );
end;
$$;

revoke all on function
  public.first_step_done(text, uuid),
  public.open_first_steps(uuid),
  public.award_first_steps(uuid),
  public.first_steps_to_json(uuid),
  public.hide_first_steps()
  from public, anon, authenticated, service_role;
grant execute on function public.hide_first_steps() to authenticated;
