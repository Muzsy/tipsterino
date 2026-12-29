-- The membership paid through Stripe: who is a member, and what a member gets.
-- Stripe is the source of truth; the Edge Function "billing" copies the state of a
-- subscription here with apply_membership(). TippCoin is never part of it.
-- Contract is verified by supabase/sql_checks/membership_checks.sql.
-- See docs/core_logic/membership.md.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('membership_enabled', 0, 0, 2,
   'Klubtagság (0 = nem vehető meg, és ami a része, mindenkinek ingyenes; 1 = be; 2 = csak a tesztelőknek)', true),
  ('membership_abroad_enabled', 0, 0, 2,
   'Klubtagság külföldi vevőknek, euróért (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);
insert into public.app_settings (key, value, min_value, max_value, description) values
  ('member_machine_games_per_day', 5, 0, 1000, 'Klubtag: ennyi választott játékot indíthat a gép ellen egy nap'),
  ('member_challenges_per_day', 10, 0, 1000, 'Klubtag: ennyi kihívást indíthat egy nap');

-- The customer of Stripe that belongs to a user, and the payment page opened last.
create table public.billing_customers (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  customer_id text unique,
  open_session_id text
);

create table public.memberships (
  subscription_id text primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  -- As Stripe calls it.
  status text not null,
  billing_interval text not null check (billing_interval in ('month', 'year')),
  started_at timestamptz not null,
  period_start timestamptz not null,
  period_end timestamptz not null,
  -- When it ends, once it was cancelled.
  ends_at timestamptz,
  -- Sold by Stripe to a customer abroad.
  is_abroad boolean not null,
  synced_at timestamptz not null default now()
);
create index memberships_user_id_idx on public.memberships (user_id);

-- What billing still has to stop at Stripe: of a deleted account, or bought twice.
create table public.subscription_cancellations (
  subscription_id text primary key,
  is_refunded boolean not null,
  created_at timestamptz not null default now()
);

alter table public.club_months add column subscription_id text;

alter table public.billing_customers enable row level security;
alter table public.memberships enable row level security;
alter table public.subscription_cancellations enable row level security;
revoke all on table public.billing_customers, public.memberships, public.subscription_cancellations
  from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Who is a member, and what that gives
-- ---------------------------------------------------------------------------

-- Until when a subscription gives access. A failed renewal ("past_due") keeps it
-- while Stripe tries the card again, then Stripe cancels. The three days are for a
-- renewal whose news is late.
create function public.membership_until(p_membership public.memberships)
returns timestamptz
language sql
immutable
set search_path = ''
as $$
  select case
    when p_membership.status not in ('active', 'trialing', 'past_due') then null
    else coalesce(p_membership.ends_at, p_membership.period_end + interval '3 days')
  end;
$$;

create function public.is_member(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.memberships m
     where m.user_id = p_user_id and public.membership_until(m) > now());
$$;

-- Everybody has what belongs to the membership while it cannot be bought.
create function public.has_member_features(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select not public.setting_on_for('membership_enabled', p_user_id) or public.is_member(p_user_id);
$$;

create or replace function public.can_design_shirt(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.setting_on_for('own_shirt_enabled', p_user_id) and public.has_member_features(p_user_id);
$$;

create or replace function public.gets_monthly_gift(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.setting_on_for('monthly_gifts_enabled', p_user_id) and public.has_member_features(p_user_id);
$$;

-- The facts of the match have to stay free, the source does not let us sell them.
create or replace function public.sees_own_tip_past(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.setting_on_for('tip_helper_enabled', p_user_id) and public.has_member_features(p_user_id);
$$;

-- The same as before, and members_only. The friends who play need no membership.
create or replace function public.cup_refusal(p_user_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
           when not public.has_member_features(p_user_id) then 'members_only'
           when count(*) >= public.app_setting('cups_per_organiser') then 'too_many_cups'
         end
    from public.cups where organiser_id = p_user_id and finished_at is null;
$$;

-- The same as before, but a member reads the higher daily limits under the same
-- key, so whoever asks for a limit does not have to know about the membership.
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
  if p_key in ('machine_games_per_day', 'challenges_per_day') and public.is_member(auth.uid()) then
    return greatest(v_value, public.app_setting('member_' || p_key));
  end if;
  return v_value;
end;
$$;

-- The same as before, but the badge follows the membership itself: the month in
-- which it is renewed later is not paid yet at its beginning.
create or replace function public.get_club_badge(p_user_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select count(*)::integer
    from public.club_months c
   where c.user_id = p_user_id and c.month <= public.gift_month()
     and public.setting_on_for('monthly_gifts_enabled', auth.uid())
     and (p_user_id = auth.uid() or exists (select 1 from public.public_profiles p where p.id = p_user_id))
     and not exists (select 1 from public.club_looks l where l.user_id = p_user_id and l.is_badge_hidden)
  having count(*) > 0 and public.is_member(p_user_id);
$$;

create or replace function public.get_my_gifts()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_month date := public.gift_month();
  v_club_months integer;
begin
  if v_user is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not public.setting_on_for('monthly_gifts_enabled', v_user) then
    return null;
  end if;
  insert into public.user_gifts (user_id, gift_code)
  select v_user, g.code
    from public.monthly_gifts g
   where (g.month = v_month and public.gets_monthly_gift(v_user))
      or (g.month <= v_month and exists (
           select 1 from public.club_months c where c.user_id = v_user and c.month = g.month))
  on conflict do nothing;
  select count(*) into v_club_months
    from public.club_months where user_id = v_user and month <= v_month;
  return jsonb_build_object(
    'club_months', v_club_months,
    'is_member', v_club_months > 0 and public.is_member(v_user),
    'is_badge_hidden', coalesce((select l.is_badge_hidden from public.club_looks l where l.user_id = v_user), false),
    'gifts', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'code', g.code,
               'kind', g.kind,
               'month', g.month,
               'is_owned', u.user_id is not null,
               'is_new', u.user_id is not null and u.opened_at is null,
               'is_used', coalesce(g.code in (p.avatar_key, l.celebration), false))
               order by g.month), '[]')
        from public.monthly_gifts g
        join public.profiles p on p.id = v_user
        left join public.user_gifts u on u.user_id = v_user and u.gift_code = g.code
        left join public.club_looks l on l.user_id = v_user
       where u.user_id is not null
          -- In December the next year is near.
          or (g.month >= date_trunc('year', v_month) and g.month < v_month + interval '12 months')));
end;
$$;

-- ---------------------------------------------------------------------------
-- For the app
-- ---------------------------------------------------------------------------

-- The day of the purchase does not count into the 14 days of the withdrawal.
create function public.withdrawal_until(p_started_at timestamptz)
returns timestamptz
language sql
stable
set search_path = ''
as $$
  select ((p_started_at at time zone 'Europe/Budapest')::date + 15)::timestamp at time zone 'Europe/Budapest';
$$;

-- {"can_buy_abroad", "membership": {"status", "interval", "renews_at", "ends_at",
--  "is_abroad", "withdraw_until"} | null}. Null while the membership is switched off
-- for somebody who has none. A member can always see and cancel it.
create function public.get_membership()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_membership public.memberships;
begin
  if v_user is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  select m.* into v_membership
    from public.memberships m
   where m.user_id = v_user and public.membership_until(m) > now()
   order by m.started_at limit 1;
  if v_membership.subscription_id is null and not public.setting_on_for('membership_enabled', v_user) then
    return null;
  end if;
  return jsonb_build_object(
    'can_buy_abroad', public.setting_on_for('membership_abroad_enabled', v_user),
    'membership', case when v_membership.subscription_id is not null then jsonb_build_object(
      'status', v_membership.status,
      'interval', v_membership.billing_interval,
      'renews_at', case when v_membership.ends_at is null then v_membership.period_end end,
      'ends_at', v_membership.ends_at,
      'is_abroad', v_membership.is_abroad,
      'withdraw_until', case when public.withdrawal_until(v_membership.started_at) > now()
                             then public.withdrawal_until(v_membership.started_at) end) end);
end;
$$;

-- ---------------------------------------------------------------------------
-- For the Edge Function
-- ---------------------------------------------------------------------------

-- Whether a user may open a payment page:
--   {"status": "ok", "customer_id", "open_session_id"}
--   {"status": "rejected", "reason": "not_available" | "already_member" | "rate_limited"}
create function public.start_membership_payment(p_user_id uuid, p_is_abroad boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_customer public.billing_customers;
begin
  if not public.setting_on_for('membership_enabled', p_user_id)
     or (p_is_abroad and not public.setting_on_for('membership_abroad_enabled', p_user_id)) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_available');
  end if;
  if public.is_member(p_user_id) then
    return jsonb_build_object('status', 'rejected', 'reason', 'already_member');
  end if;
  if not public.consume_bonus_rpc_token(p_user_id, 'membership_payment', 3600, 20) then
    return jsonb_build_object('status', 'rejected', 'reason', 'rate_limited');
  end if;
  select * into v_customer from public.billing_customers where user_id = p_user_id;
  return jsonb_build_object('status', 'ok', 'customer_id', v_customer.customer_id,
                            'open_session_id', v_customer.open_session_id);
end;
$$;

create function public.save_payment_session(p_user_id uuid, p_session_id text)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.billing_customers (user_id, open_session_id) values (p_user_id, p_session_id)
  on conflict (user_id) do update set open_session_id = excluded.open_session_id;
$$;

-- What Stripe knows a user by, and the subscription that can still be withdrawn
-- from: {"customer_id", "open_session_id", "withdrawable_id"}.
create function public.get_billing_customer(p_user_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'customer_id', (select customer_id from public.billing_customers where user_id = p_user_id),
    'open_session_id', (select open_session_id from public.billing_customers where user_id = p_user_id),
    'withdrawable_id', (
      select m.subscription_id from public.memberships m
       where m.user_id = p_user_id and public.membership_until(m) > now()
         and public.withdrawal_until(m.started_at) > now()
       order by m.started_at limit 1));
$$;

-- Copies the present state of a subscription. Safe to repeat, and news that comes
-- late changes nothing, because the caller always reads the state from Stripe.
create function public.apply_membership(
  p_subscription_id text, p_user_id uuid, p_customer_id text, p_status text, p_interval text,
  p_started_at timestamptz, p_period_start timestamptz, p_period_end timestamptz,
  p_ends_at timestamptz, p_is_abroad boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_first date := date_trunc('month', p_period_start at time zone 'Europe/Budapest')::date;
  v_is_live boolean := p_status in ('active', 'trialing', 'past_due');
begin
  perform pg_advisory_xact_lock(hashtext('apply_membership'), hashtext(p_user_id::text));
  if not exists (select 1 from public.profiles where id = p_user_id) then
    -- Paid on a page that was still open when the account was deleted.
    if v_is_live then
      insert into public.subscription_cancellations (subscription_id, is_refunded)
      values (p_subscription_id, true) on conflict do nothing;
    end if;
    return;
  end if;

  insert into public.billing_customers (user_id, customer_id) values (p_user_id, p_customer_id)
  on conflict (user_id) do update set customer_id = excluded.customer_id;
  insert into public.memberships as m
    (subscription_id, user_id, status, billing_interval, started_at, period_start, period_end, ends_at, is_abroad)
  values (p_subscription_id, p_user_id, p_status, p_interval, p_started_at, p_period_start, p_period_end,
          p_ends_at, p_is_abroad)
  on conflict (subscription_id) do update
    set status = excluded.status, billing_interval = excluded.billing_interval,
        period_start = excluded.period_start, period_end = excluded.period_end,
        ends_at = excluded.ends_at, synced_at = now()
    -- Stripe never revives one that ended.
    where m.status <> 'canceled';
  if not found then
    return;
  end if;

  -- Two payment pages at the same time: the one that began later is given back.
  if v_is_live and exists (
       select 1 from public.memberships m
        where m.user_id = p_user_id and m.subscription_id <> p_subscription_id
          and public.membership_until(m) > now()
          and (m.started_at, m.subscription_id) < (p_started_at, p_subscription_id)) then
    insert into public.subscription_cancellations (subscription_id, is_refunded)
    values (p_subscription_id, true) on conflict do nothing;
    return;
  end if;

  -- The months behind the badge and the gifts: the paid ones, a year ahead too.
  if p_status = 'active' then
    insert into public.club_months (user_id, month, subscription_id)
    select p_user_id, (v_first + make_interval(months => step))::date, p_subscription_id
      from generate_series(0, case p_interval when 'year' then 11 else 0 end) as step
    on conflict do nothing;
  elsif p_status = 'canceled' then
    delete from public.club_months
     where subscription_id = p_subscription_id and month > public.gift_month();
  else
    delete from public.club_months
     where subscription_id = p_subscription_id and month >= v_first;
  end if;
end;
$$;

-- The account is deleted: nothing may be charged any more.
create function public.cancel_deleted_membership()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.subscription_cancellations (subscription_id, is_refunded)
  values (old.subscription_id, false) on conflict do nothing;
  return null;
end;
$$;
create trigger memberships_cancel after delete on public.memberships
  for each row when (old.status not in ('canceled', 'incomplete_expired'))
  execute function public.cancel_deleted_membership();

-- Starts the Edge Function. Null while the Vault settings are missing.
create function public.trigger_billing()
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_secret text;
begin
  select decrypted_secret into v_url from vault.decrypted_secrets where name = 'billing_url';
  select decrypted_secret into v_secret from vault.decrypted_secrets where name = 'billing_secret';
  if v_url is null or v_secret is null then
    return null;
  end if;
  return net.http_post(
    url := v_url,
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-billing-secret', v_secret),
    body := '{}'::jsonb,
    timeout_milliseconds := 60000);
end;
$$;

create function public.start_billing()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.trigger_billing();
  return null;
exception when others then
  -- The account has to be deleted even so; the schedule tries it again.
  raise warning 'start_billing failed: %', sqlerrm;
  return null;
end;
$$;
create trigger subscription_cancellations_start after insert on public.subscription_cancellations
  for each statement execute function public.start_billing();

create function public.retry_billing()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.subscription_cancellations) then
    perform public.trigger_billing();
  end if;
end;
$$;

create function public.get_subscription_cancellations()
returns table (subscription_id text, is_refunded boolean)
language sql
stable
security definer
set search_path = ''
as $$
  select c.subscription_id, c.is_refunded
    from public.subscription_cancellations c order by c.created_at limit 20;
$$;

create function public.finish_subscription_cancellation(p_subscription_id text)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.subscription_cancellations where subscription_id = p_subscription_id;
$$;

revoke all on function
  public.membership_until(public.memberships),
  public.is_member(uuid),
  public.has_member_features(uuid),
  public.withdrawal_until(timestamptz),
  public.get_membership(),
  public.start_membership_payment(uuid, boolean),
  public.save_payment_session(uuid, text),
  public.get_billing_customer(uuid),
  public.apply_membership(text, uuid, text, text, text, timestamptz, timestamptz, timestamptz, timestamptz, boolean),
  public.cancel_deleted_membership(),
  public.trigger_billing(),
  public.start_billing(),
  public.retry_billing(),
  public.get_subscription_cancellations(),
  public.finish_subscription_cancellation(text)
  from public, anon, authenticated, service_role;
grant execute on function public.get_membership() to authenticated;
grant execute on function
  public.start_membership_payment(uuid, boolean),
  public.save_payment_session(uuid, text),
  public.get_billing_customer(uuid),
  public.apply_membership(text, uuid, text, text, text, timestamptz, timestamptz, timestamptz, timestamptz, boolean),
  public.get_subscription_cancellations(),
  public.finish_subscription_cancellation(text)
  to service_role;

select cron.schedule('retry-billing', '*/10 * * * *', 'select public.retry_billing()');
