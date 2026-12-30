-- An admin can correct the points of the shop (TippDuck) of a user on the admin
-- page, the same way as the TippCoin balance: the decision keeps who, why and how
-- much. Contract is verified by supabase/sql_checks/staff_checks.sql.
-- See docs/core_logic/admin.md.

alter table public.staff_decisions
  drop constraint staff_decisions_actions_check,
  add constraint staff_decisions_actions_check check (
    cardinality(actions) > 0
    and actions <@ array['warn', 'remove_content', 'rename_user', 'rename_team',
                         'suspend', 'lift_suspension', 'adjust_balance', 'adjust_points']);

-- As before, and adjust_points (admins only) adds p_amount to the points. It
-- cannot be in one decision with adjust_balance, because they share p_amount.
create or replace function public.staff_decide(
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
     and (p_actions && array['adjust_balance', 'adjust_points']
          or ('suspend' = any (p_actions) and coalesce(p_days, 1000) > 30)) then
    raise exception 'admin_only' using errcode = '42501';
  end if;
  if 'rename_user' = any (p_actions) and 'rename_team' = any (p_actions)
     or 'suspend' = any (p_actions) and 'lift_suspension' = any (p_actions)
     or p_actions @> array['adjust_balance', 'adjust_points']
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

  if 'adjust_points' = any (p_actions) then
    begin
      perform public.admin_adjust_shop_points(p_user_id, p_amount, v_id::text);
    exception when sqlstate 'SH001' then
      raise exception 'insufficient_balance' using errcode = 'ST001';
    end;
  end if;

  insert into public.staff_decisions
    (id, staff_id, user_id, report_id, actions, reason, suspended_until, old_name, new_name, amount)
  values
    (v_id, auth.uid(), p_user_id, p_report_id, p_actions, btrim(p_reason), v_until, v_old_name,
     case when v_old_name is not null then v_name end,
     case when p_actions && array['adjust_balance', 'adjust_points'] then p_amount end);
  return jsonb_build_object('done', true);
exception when sqlstate 'ST001' then
  -- Everything above is undone.
  return jsonb_build_object('done', false, 'reason', sqlerrm);
end;
$$;

-- As before, and an admin also sees the points.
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
                'balance', coalesce((select tippcoins from public.user_stats where user_id = p.id), 0),
                'points', public.shop_balance(p.id))
              else '{}'::jsonb end
      from public.profiles p
      join auth.users u on u.id = p.id
      left join public.staff s on s.user_id = p.id
      left join public.team_members m on m.user_id = p.id and m.left_at is null
      left join public.teams t on t.id = m.team_id
     where p.id = p_user_id);
end;
$$;
