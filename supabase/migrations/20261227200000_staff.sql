-- The admin page: reports, users, decisions about them, and settings.
-- Contract is verified by supabase/sql_checks/staff_checks.sql.
-- See docs/core_logic/admin.md.
--
-- Clients have no privilege on the tables. Every function starts with
-- require_staff(), so hiding the page in the app is not what protects it.

create table public.staff (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  -- An admin can only be added here, on the server. Admins appoint moderators.
  role text not null check (role in ('admin', 'moderator')),
  added_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);
create index staff_added_by_idx on public.staff (added_by);

alter table public.reports
  add column resolution text check (resolution in ('dismissed', 'actioned')),
  add column resolved_by uuid references public.profiles (id) on delete set null;
create index reports_resolved_by_idx on public.reports (resolved_by);

-- One row per decision about a user. It may hold several measures, because the
-- user gets one email about it. It is deleted with the account of the user.
create table public.staff_decisions (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  staff_id uuid references public.profiles (id) on delete set null,
  user_id uuid not null references public.profiles (id) on delete cascade,
  report_id uuid references public.reports (id) on delete set null,
  actions text[] not null check (
    cardinality(actions) > 0
    and actions <@ array['warn', 'remove_content', 'rename_user', 'rename_team',
                         'suspend', 'lift_suspension', 'adjust_balance']),
  reason text not null check (char_length(btrim(reason)) between 1 and 500),
  -- Null for a suspension without an end.
  suspended_until timestamptz,
  old_name text,
  new_name text,
  amount integer,
  -- When the email about the decision was sent, which the terms promise.
  notified_at timestamptz
);
create index staff_decisions_user_idx on public.staff_decisions (user_id, created_at desc);
create index staff_decisions_staff_idx on public.staff_decisions (staff_id);
create index staff_decisions_report_idx on public.staff_decisions (report_id);
create index staff_decisions_created_idx on public.staff_decisions (created_at desc);

alter table public.staff enable row level security;
alter table public.staff_decisions enable row level security;
revoke all on table public.staff, public.staff_decisions
  from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Suspension
-- ---------------------------------------------------------------------------

-- The sign-in service refuses a user until auth.users.banned_until, both when
-- signing in and when renewing the token.
create function public.is_suspended(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select banned_until > now() from auth.users where id = p_user_id), false);
$$;

-- A token issued before the suspension lives for up to an hour. Until then this
-- keeps the user from reaching others.
create function public.refuse_suspended_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if public.is_suspended(auth.uid()) then
    raise exception 'account_suspended' using errcode = '42501';
  end if;
  return new;
end;
$$;

create trigger messages_refuse_suspended
  before insert on public.messages
  for each row execute function public.refuse_suspended_user();
create trigger team_messages_refuse_suspended
  before insert on public.team_messages
  for each row when (new.kind = 'user') execute function public.refuse_suspended_user();
create trigger friends_refuse_suspended
  before insert on public.friends
  for each row execute function public.refuse_suspended_user();
create trigger teams_refuse_suspended
  before insert or update of name on public.teams
  for each row when (new.name is not null) execute function public.refuse_suspended_user();

-- ---------------------------------------------------------------------------
-- Who is on the staff
-- ---------------------------------------------------------------------------
create function public.own_staff_role()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select s.role from public.staff s
   where s.user_id = auth.uid() and not public.is_suspended(s.user_id);
$$;

-- Returns the role of the caller, or refuses the call.
create function public.require_staff(p_admin boolean default false)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_role text := public.own_staff_role();
begin
  if v_role is null or (p_admin and v_role <> 'admin') then
    raise exception 'staff_only' using errcode = '42501';
  end if;
  return v_role;
end;
$$;

-- Whether the caller may take measures against the user: nobody against
-- themselves or an admin, and only an admin against a moderator.
create function public.staff_may_act_on(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_user_id <> auth.uid()
     and not exists (
       select 1 from public.staff s
        where s.user_id = p_user_id
          and (s.role = 'admin' or public.own_staff_role() <> 'admin'));
$$;

-- ---------------------------------------------------------------------------
-- Reports
-- ---------------------------------------------------------------------------

-- Reports of the same message, profile or team name share target_key and are
-- decided together. A moderator does not see reports about themselves.
create function public.staff_visible_reports()
returns table (report public.reports, target_key text)
language sql
stable
security definer
set search_path = ''
as $$
  select r,
         case when r.target_type in ('profile', 'team')
              then r.target_type || r.reported_user_id
              else coalesce(r.message_id, r.team_message_id, r.id)::text end
    from public.reports r
   where public.own_staff_role() = 'admin'
      or (public.own_staff_role() = 'moderator' and r.reported_user_id <> auth.uid());
$$;

-- The role of the caller and what waits for them. Anyone signed in may ask;
-- role is null for users who are not on the staff.
create function public.staff_status()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'role', public.own_staff_role(),
    'open_reports', (select count(distinct v.target_key)
                       from public.staff_visible_reports() v
                      where (v.report).resolved_at is null),
    'unsent_emails', case when public.own_staff_role() = 'admin'
                          then (select count(*) from public.staff_decisions where notified_at is null)
                          else 0 end);
$$;

-- Open reports, oldest first, or the latest closed ones. At most 100 targets.
-- Only an admin sees who sent a report.
create function public.staff_list_reports(p_open boolean default true)
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_is_admin boolean := public.require_staff() = 'admin';
begin
  return query
    with targets as (
      select (array_agg(v.report order by (v.report).created_at))[1] as r,
             jsonb_agg(jsonb_build_object(
               'reason', (v.report).reason,
               'note', (v.report).note,
               'created_at', (v.report).created_at,
               'reporter', case when v_is_admin then s.nickname end)
               order by (v.report).created_at) as entries
        from public.staff_visible_reports() v
        left join public.profiles s on s.id = (v.report).reporter_id
       where ((v.report).resolved_at is null) = p_open
       group by v.target_key, (v.report).resolved_at
    )
    select jsonb_build_object(
             'id', (t.r).id,
             'created_at', (t.r).created_at,
             'target_type', (t.r).target_type,
             'content', (t.r).content,
             'user', jsonb_build_object('id', p.id, 'nickname', p.nickname, 'avatar_key', p.avatar_key),
             'entries', t.entries,
             'can_act', public.staff_may_act_on(p.id),
             'can_remove', (t.r).message_id is not null
                           or exists (select 1 from public.team_messages x
                                       where x.id = (t.r).team_message_id and x.deleted_at is null),
             'earlier_decisions', (select count(*) from public.staff_decisions d where d.user_id = p.id),
             'resolved_at', (t.r).resolved_at,
             'resolution', (t.r).resolution,
             'resolved_by', b.nickname)
      from targets t
      join public.profiles p on p.id = (t.r).reported_user_id
      left join public.profiles b on b.id = (t.r).resolved_by
     order by case when p_open then (t.r).created_at end, (t.r).resolved_at desc
     limit 100;
end;
$$;

-- Closes every open report of the same target. Returns the given report, or null
-- when it is closed already or not visible to the caller.
create function public.close_reports(p_report_id uuid, p_resolution text)
returns public.reports
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_report public.reports;
  v_key text;
begin
  -- Two decisions about one target wait for each other.
  perform pg_advisory_xact_lock(hashtextextended('staff_reports', 0));
  select v.target_key into v_key
    from public.staff_visible_reports() v
   where (v.report).id = p_report_id and (v.report).resolved_at is null;
  if not found then
    return null;
  end if;
  select * into v_report from public.reports where id = p_report_id;
  update public.reports r
     set resolved_at = now(), resolution = p_resolution, resolved_by = auth.uid()
    from public.staff_visible_reports() v
   where (v.report).id = r.id and v.target_key = v_key and r.resolved_at is null;
  return v_report;
end;
$$;

-- Returns {"done": true} or {"done": false, "reason": "already_resolved"}.
create function public.staff_dismiss_report(p_report_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_report public.reports;
begin
  perform public.require_staff();
  v_report := public.close_reports(p_report_id, 'dismissed');
  if v_report.id is null then
    return jsonb_build_object('done', false, 'reason', 'already_resolved');
  end if;
  return jsonb_build_object('done', true);
end;
$$;

-- ---------------------------------------------------------------------------
-- Decisions
-- ---------------------------------------------------------------------------

-- Takes one or more measures against a user, all of them or none, and closes the
-- report they answer. p_days belongs to suspend (null: without an end, admins
-- only), p_name to the two renames, p_amount to adjust_balance (admins only).
--
-- Returns {"done": true} or {"done": false, "reason": ...} with protected,
-- already_resolved, content_gone, invalid_name, name_taken, no_team or
-- insufficient_balance.
create function public.staff_decide(
  p_user_id uuid,
  p_actions text[],
  p_reason text,
  p_report_id uuid default null,
  p_days integer default null,
  p_name text default null,
  p_amount integer default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_is_admin boolean := public.require_staff() = 'admin';
  v_id uuid := gen_random_uuid();
  v_report public.reports;
  v_name text := btrim(p_name);
  v_old_name text;
  v_team_id uuid;
  v_until timestamptz;
begin
  if not v_is_admin
     and ('adjust_balance' = any (p_actions)
          or ('suspend' = any (p_actions) and coalesce(p_days, 1000) > 30)) then
    raise exception 'admin_only' using errcode = '42501';
  end if;
  if 'rename_user' = any (p_actions) and 'rename_team' = any (p_actions)
     or 'suspend' = any (p_actions) and 'lift_suspension' = any (p_actions)
     or p_days not between 1 and 3650 then
    raise exception 'invalid_decision' using errcode = '22023';
  end if;
  if not public.staff_may_act_on(p_user_id) then
    raise exception 'protected' using errcode = 'ST001';
  end if;

  if p_report_id is not null then
    v_report := public.close_reports(p_report_id, 'actioned');
    if v_report.id is null or v_report.reported_user_id <> p_user_id then
      raise exception 'already_resolved' using errcode = 'ST001';
    end if;
  end if;

  if 'remove_content' = any (p_actions) then
    if v_report.message_id is not null then
      delete from public.messages where id = v_report.message_id;
    else
      update public.team_messages
         set content = null, deleted_at = now()
       where id = v_report.team_message_id and kind = 'user' and deleted_at is null;
    end if;
    if not found then
      raise exception 'content_gone' using errcode = 'ST001';
    end if;
  end if;

  if 'rename_user' = any (p_actions) then
    v_name := lower(v_name);
    if v_name is null or v_name !~ '^[a-z0-9_.]{3,20}$' then
      raise exception 'invalid_name' using errcode = 'ST001';
    end if;
    select nickname into v_old_name from public.profiles where id = p_user_id for update;
    begin
      update public.profiles set nickname = v_name where id = p_user_id;
    exception when unique_violation then
      raise exception 'name_taken' using errcode = 'ST001';
    end;
  end if;

  if 'rename_team' = any (p_actions) then
    if not public.is_valid_team_name(p_name) then
      raise exception 'invalid_name' using errcode = 'ST001';
    end if;
    select t.id, t.name into v_team_id, v_old_name
      from public.team_members m
      join public.teams t on t.id = m.team_id
     where m.user_id = p_user_id and m.is_captain and m.left_at is null
       for update of t;
    if v_team_id is null then
      raise exception 'no_team' using errcode = 'ST001';
    end if;
    update public.teams set name = v_name where id = v_team_id;
  end if;

  if 'suspend' = any (p_actions) then
    v_until := now() + make_interval(days => p_days);
    -- The sign-in service cannot read "infinity".
    update auth.users
       set banned_until = coalesce(v_until, now() + interval '100 years')
     where id = p_user_id;
  elsif 'lift_suspension' = any (p_actions) then
    update auth.users set banned_until = null where id = p_user_id;
  end if;

  if 'adjust_balance' = any (p_actions) then
    begin
      perform public.admin_adjust_tippcoins(p_user_id, p_amount, p_reason, v_id::text);
    exception when sqlstate 'TC001' then
      raise exception 'insufficient_balance' using errcode = 'ST001';
    end;
  end if;

  insert into public.staff_decisions
    (id, staff_id, user_id, report_id, actions, reason, suspended_until, old_name, new_name, amount)
  values
    (v_id, auth.uid(), p_user_id, p_report_id, p_actions, btrim(p_reason), v_until, v_old_name,
     case when v_old_name is not null then v_name end,
     case when 'adjust_balance' = any (p_actions) then p_amount end);
  return jsonb_build_object('done', true);
exception when sqlstate 'ST001' then
  -- Everything above is undone.
  return jsonb_build_object('done', false, 'reason', sqlerrm);
end;
$$;

-- The latest 100 decisions, of one user if given. The email address is for
-- admins, who send the emails.
create function public.staff_list_decisions(
  p_user_id uuid default null,
  p_only_unsent boolean default false
)
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_is_admin boolean := public.require_staff() = 'admin';
begin
  return query
    select jsonb_build_object(
             'id', d.id,
             'created_at', d.created_at,
             'user', jsonb_build_object('id', p.id, 'nickname', p.nickname, 'avatar_key', p.avatar_key),
             'email', case when v_is_admin then u.email end,
             'staff', s.nickname,
             'actions', to_jsonb(d.actions),
             'reason', d.reason,
             'content', r.content,
             'suspended_until', d.suspended_until,
             'old_name', d.old_name,
             'new_name', d.new_name,
             'amount', d.amount,
             'notified_at', d.notified_at)
      from public.staff_decisions d
      join public.profiles p on p.id = d.user_id
      join auth.users u on u.id = d.user_id
      left join public.profiles s on s.id = d.staff_id
      left join public.reports r on r.id = d.report_id
     where (p_user_id is null or d.user_id = p_user_id)
       and (not p_only_unsent or d.notified_at is null)
     order by d.created_at desc
     limit 100;
end;
$$;

create function public.staff_mark_notified(p_decision_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.require_staff(p_admin => true);
  update public.staff_decisions set notified_at = now()
   where id = p_decision_id and notified_at is null;
end;
$$;

-- ---------------------------------------------------------------------------
-- Users
-- ---------------------------------------------------------------------------

-- Newest first, at most 50. An admin can also search by email address.
create function public.staff_list_users(
  p_query text default '',
  p_only_suspended boolean default false
)
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_is_admin boolean := public.require_staff() = 'admin';
  v_query text := lower(btrim(coalesce(p_query, '')));
begin
  return query
    select jsonb_build_object(
             'id', p.id,
             'nickname', p.nickname,
             'avatar_key', p.avatar_key,
             'created_at', p.created_at,
             'role', s.role,
             'is_suspended', coalesce(u.banned_until > now(), false),
             'open_reports', (select count(*) from public.staff_visible_reports() v
                               where (v.report).reported_user_id = p.id
                                 and (v.report).resolved_at is null))
      from public.profiles p
      join auth.users u on u.id = p.id
      left join public.staff s on s.user_id = p.id
     where (v_query = ''
            or position(v_query in p.nickname) > 0
            or (v_is_admin and position(v_query in lower(u.email)) > 0))
       and (not p_only_suspended or u.banned_until > now())
     order by p.created_at desc, p.id
     limit 50;
end;
$$;

-- One user, null when there is none. What other players cannot see (email
-- address, balance, last sign-in) is for admins only.
create function public.staff_get_user(p_user_id uuid)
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

-- Makes a user a moderator, or an ordinary user again. Admins are out of reach.
create function public.staff_set_moderator(p_user_id uuid, p_is_moderator boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.require_staff(p_admin => true);
  if p_is_moderator then
    insert into public.staff (user_id, role, added_by)
    values (p_user_id, 'moderator', auth.uid())
    on conflict do nothing;
  else
    delete from public.staff where user_id = p_user_id and role = 'moderator';
  end if;
end;
$$;

-- Deletes an account for good, like delete_own_account(). The nickname has to be
-- repeated, so that a wrong tap cannot do it.
-- Returns {"done": true} or {"done": false, "reason": ...} with protected or
-- wrong_name.
create function public.staff_delete_user(p_user_id uuid, p_nickname text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.require_staff(p_admin => true);
  if not public.staff_may_act_on(p_user_id) then
    return jsonb_build_object('done', false, 'reason', 'protected');
  end if;
  if not exists (select 1 from public.profiles
                  where id = p_user_id and nickname = lower(btrim(p_nickname))) then
    return jsonb_build_object('done', false, 'reason', 'wrong_name');
  end if;
  delete from auth.users where id = p_user_id;
  return jsonb_build_object('done', true);
end;
$$;

-- ---------------------------------------------------------------------------
-- Settings
-- ---------------------------------------------------------------------------

-- Every setting with its limits. The bonuses come from reward_definitions,
-- where 0 means that the bonus is off.
create function public.staff_list_settings()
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
                              'description', x.description, 'updated_at', x.updated_at)
      from (
        select code || '_amount' as key, case when enabled then amount else 0 end as value,
               0 as min_value, 100000 as max_value,
               case code when 'signup_bonus' then 'Regisztrációs bónusz (TippCoin, 0 = ki)'
                         else 'Napi bónusz (TippCoin, 0 = ki)' end as description,
               updated_at
          from public.reward_definitions
         where code in ('signup_bonus', 'daily_bonus')
        union all
        select key, value, min_value, max_value, description, updated_at
          from public.app_settings
      ) x
     order by x.key;
end;
$$;

-- An unchanged value is not written: updated_at of feed_enabled decides which
-- tips friends see (feed_since()).
-- Returns {"done": true} or {"done": false, "reason": ...} with out_of_range or
-- conflict (a rule between settings, for example stake_min <= stake_max).
create function public.staff_change_setting(p_key text, p_value integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_setting public.app_settings;
begin
  perform public.require_staff(p_admin => true);
  if p_key in ('signup_bonus_amount', 'daily_bonus_amount') then
    if p_value is null or p_value not between 0 and 100000 then
      return jsonb_build_object('done', false, 'reason', 'out_of_range');
    end if;
    update public.reward_definitions
       set amount = p_value, enabled = p_value > 0
     where code = replace(p_key, '_amount', '')
       and (amount, enabled) is distinct from (p_value, p_value > 0);
    return jsonb_build_object('done', true);
  end if;

  select * into v_setting from public.app_settings where key = p_key for update;
  if not found then
    raise exception 'unknown app setting: %', p_key using errcode = 'no_data_found';
  end if;
  if p_value is null or p_value not between v_setting.min_value and v_setting.max_value then
    return jsonb_build_object('done', false, 'reason', 'out_of_range');
  end if;
  begin
    update public.app_settings set value = p_value where key = p_key and value <> p_value;
  exception when check_violation then
    return jsonb_build_object('done', false, 'reason', 'conflict');
  end;
  return jsonb_build_object('done', true);
end;
$$;

-- The latest 50 changes. changed_by is a nickname, or the database user for a
-- change made on the server.
create function public.staff_list_setting_changes()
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
             'key', l.setting || case when l.source_table = 'reward_definitions' then '_' || l.field else '' end,
             'old_value', l.old_value,
             'new_value', l.new_value,
             'changed_at', l.changed_at,
             'changed_by', coalesce(p.nickname, l.changed_by))
      from public.app_settings_log l
      left join public.profiles p on p.id::text = l.changed_by
     where l.field in ('value', 'amount', 'enabled') and l.old_value is not null
     order by l.id desc
     limit 50;
end;
$$;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
revoke all on function
  public.is_suspended(uuid),
  public.refuse_suspended_user(),
  public.own_staff_role(),
  public.require_staff(boolean),
  public.staff_may_act_on(uuid),
  public.staff_visible_reports(),
  public.close_reports(uuid, text),
  public.staff_status(),
  public.staff_list_reports(boolean),
  public.staff_dismiss_report(uuid),
  public.staff_decide(uuid, text[], text, uuid, integer, text, integer),
  public.staff_list_decisions(uuid, boolean),
  public.staff_mark_notified(uuid),
  public.staff_list_users(text, boolean),
  public.staff_get_user(uuid),
  public.staff_set_moderator(uuid, boolean),
  public.staff_delete_user(uuid, text),
  public.staff_list_settings(),
  public.staff_change_setting(text, integer),
  public.staff_list_setting_changes()
  from public, anon, authenticated, service_role;
grant execute on function
  public.staff_status(),
  public.staff_list_reports(boolean),
  public.staff_dismiss_report(uuid),
  public.staff_decide(uuid, text[], text, uuid, integer, text, integer),
  public.staff_list_decisions(uuid, boolean),
  public.staff_mark_notified(uuid),
  public.staff_list_users(text, boolean),
  public.staff_get_user(uuid),
  public.staff_set_moderator(uuid, boolean),
  public.staff_delete_user(uuid, text),
  public.staff_list_settings(),
  public.staff_change_setting(text, integer),
  public.staff_list_setting_changes()
  to authenticated;
