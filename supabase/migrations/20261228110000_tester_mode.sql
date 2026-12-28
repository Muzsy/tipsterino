-- A new feature can be switched on for the testers only, on the live site too.
-- Contract is verified by supabase/sql_checks/tester_mode_checks.sql.
-- See docs/core_logic/admin.md.

-- Accounts that see features in tester mode. The staff always does.
create table public.testers (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  added_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);
create index testers_added_by_idx on public.testers (added_by);
alter table public.testers enable row level security;
revoke all on table public.testers from public, anon, authenticated, service_role;

-- Switches with tester_mode have a third value: 2 = only for testers.
alter table public.app_settings
  add column tester_mode boolean not null default false,
  add constraint app_settings_tester_mode_range
    check (not tester_mode or (min_value = 0 and max_value = 2));
comment on column public.app_settings.tester_mode is
  'A switch where 2 means: on for the testers only. Read it through app_setting().';

-- Left out on purpose: feed_enabled shows the tips of others, teams_enabled lets
-- a tester invite others, and push_enabled is decided by the sender.
update public.app_settings
   set tester_mode = true, max_value = 2,
       description = replace(description, '1 = be)', '1 = be, 2 = csak a tesztelőknek)')
 where key in ('daily_question_enabled', 'badges_enabled', 'machine_enabled',
               'match_data_enabled', 'club_crests_enabled');

create function public.is_tester(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.testers t where t.user_id = p_user_id)
      or exists (select 1 from public.staff s where s.user_id = p_user_id);
$$;

-- Whether a switch is on for one user. For jobs that work for many users.
create function public.setting_on_for(p_key text, p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select s.value = 1 or (s.tester_mode and s.value = 2 and public.is_tester(p_user_id))
    from public.app_settings s where s.key = p_key;
$$;

-- Whether a switch is on for every user.
create function public.setting_on_for_all(p_key text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select s.value = 1 from public.app_settings s where s.key = p_key;
$$;

-- A switch in tester mode is answered as 1 or 0, so its readers need not know
-- about it: 1 for a tester, 0 for other users and guests, and 1 for the
-- scheduled jobs and the Edge Functions, which prepare the data. A job that
-- gives something to users has to ask setting_on_for().
create or replace function public.app_setting(p_key text)
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_value integer;
  v_tester_mode boolean;
begin
  select s.value, s.tester_mode into v_value, v_tester_mode
    from public.app_settings s where s.key = p_key;
  if not found then
    raise exception 'unknown app setting: %', p_key using errcode = 'no_data_found';
  end if;
  if v_tester_mode and v_value = 2 then
    return case
      when auth.uid() is not null then public.is_tester(auth.uid())::integer
      when auth.role() = 'anon' then 0
      else 1
    end;
  end if;
  return v_value;
end;
$$;

create or replace function public.get_app_settings()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((select jsonb_object_agg(s.key, public.app_setting(s.key))
                     from public.app_settings s), '{}'::jsonb)
      || coalesce((
           select jsonb_object_agg(code || '_amount', case when enabled then amount else 0 end)
             from public.reward_definitions
            where code in ('signup_bonus', 'daily_bonus')
         ), '{}'::jsonb);
$$;

-- Tasks are the same for everyone, so one about a feature in tester mode waits.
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
       and (t.requires_setting is null or public.setting_on_for_all(t.requires_setting))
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

-- Gives the badges reached by a user, or by everyone something was decided for
-- lately. Repeatable: a badge is given once and never taken back.
create or replace function public.award_badges(p_user_id uuid default null)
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
       and public.setting_on_for('badges_enabled', c.user_id)
       and (b.requires_setting is null or public.setting_on_for(b.requires_setting, c.user_id))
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

-- ---------------------------------------------------------------------------
-- Admin page
-- ---------------------------------------------------------------------------
create function public.staff_set_tester(p_user_id uuid, p_is_tester boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.require_staff(p_admin => true);
  if p_is_tester then
    insert into public.testers (user_id, added_by) values (p_user_id, auth.uid())
    on conflict do nothing;
  else
    delete from public.testers where user_id = p_user_id;
  end if;
end;
$$;

create or replace function public.staff_get_user(p_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_is_admin boolean := public.require_staff() = 'admin';
begin
  return (
    select jsonb_build_object(
             'id', p.id,
             'nickname', p.nickname,
             'avatar_key', p.avatar_key,
             'created_at', p.created_at,
             'role', s.role,
             'can_act', public.staff_may_act_on(p.id),
             'is_suspended', coalesce(u.banned_until > now(), false),
             'suspended_until', case when u.banned_until between now() and now() + interval '50 years'
                                     then u.banned_until end,
             'team_name', t.name,
             'is_captain', coalesce(m.is_captain, false),
             'open_reports', (select count(*) from public.staff_visible_reports() v
                               where (v.report).reported_user_id = p.id
                                 and (v.report).resolved_at is null),
             'reports', (select count(*) from public.staff_visible_reports() v
                          where (v.report).reported_user_id = p.id))
           || case when v_is_admin then jsonb_build_object(
                'email', u.email,
                'is_email_confirmed', u.email_confirmed_at is not null,
                'last_sign_in_at', u.last_sign_in_at,
                'is_tester', exists (select 1 from public.testers x where x.user_id = p.id),
                'balance', coalesce((select tippcoins from public.user_stats where user_id = p.id), 0))
              else '{}'::jsonb end
      from public.profiles p
      join auth.users u on u.id = p.id
      left join public.staff s on s.user_id = p.id
      left join public.team_members m on m.user_id = p.id and m.left_at is null
      left join public.teams t on t.id = m.team_id
     where p.id = p_user_id);
end;
$$;

create or replace function public.staff_list_settings()
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.require_staff(p_admin => true);
  return query
    select jsonb_build_object('key', x.key, 'value', x.value, 'min', x.min_value, 'max', x.max_value,
                              'description', x.description, 'updated_at', x.updated_at,
                              'tester_mode', x.tester_mode)
      from (
        select code || '_amount' as key, case when enabled then amount else 0 end as value,
               0 as min_value, 100000 as max_value,
               case code when 'signup_bonus' then 'Regisztrációs bónusz (TippCoin, 0 = ki)'
                         else 'Napi bónusz (TippCoin, 0 = ki)' end as description,
               updated_at, false as tester_mode
          from public.reward_definitions
         where code in ('signup_bonus', 'daily_bonus')
        union all
        select key, value, min_value, max_value, description, updated_at, tester_mode
          from public.app_settings
      ) x
     order by x.key;
end;
$$;

revoke all on function
  public.is_tester(uuid),
  public.setting_on_for(text, uuid),
  public.setting_on_for_all(text),
  public.staff_set_tester(uuid, boolean)
  from public, anon, authenticated, service_role;
grant execute on function public.staff_set_tester(uuid, boolean) to authenticated;
