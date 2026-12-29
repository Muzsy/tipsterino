-- "VAR": points of the shop give back a part of a ticket that one tip lost.
-- Contract is verified by supabase/sql_checks/ticket_rescue_checks.sql.
-- See docs/core_logic/shop.md.
--
-- The ticket itself stays lost, so the leaderboard, the statistics, the tasks and
-- the badges do not change. Only TippCoin comes, in a movement of its own.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('ticket_rescue_enabled', 0, 0, 2,
   'VAR: egy tippen elbukott szelvény mentése pacsiért (0 = ki, 1 = be, 2 = csak a tesztelőknek); a bolt is kell hozzá', true);
insert into public.app_settings (key, value, min_value, max_value, description) values
  ('ticket_rescue_price', 30, 1, 10000, 'VAR: ára pacsiban'),
  ('ticket_rescue_max_payout', 300, 1, 100000, 'VAR: legfeljebb ennyi TippCoin jár vissza'),
  ('ticket_rescues_per_month', 1, 0, 100, 'VAR: havonta ennyiszer kérhető'),
  ('ticket_rescue_min_tips', 3, 2, 20, 'VAR: legalább ennyi tippes szelvényre'),
  ('ticket_rescue_days', 7, 1, 60, 'VAR: a szelvény utolsó meccse után ennyi napig kérhető');

alter table public.coins_ledger drop constraint coins_ledger_type_sign;
alter table public.coins_ledger add constraint coins_ledger_type_sign check (
  case
    when type in ('opening_balance', 'signup_bonus', 'daily_bonus', 'payout', 'refund', 'rescue')
      then amount > 0
    when type = 'stake' then amount < 0
    when type = 'adjustment' then amount <> 0
    else false
  end);

alter table public.shop_ledger drop constraint shop_ledger_type_sign;
alter table public.shop_ledger add constraint shop_ledger_type_sign check (
  case
    when type in ('challenge', 'team_match', 'machine') then amount > 0 and game_at is not null
    when type in ('purchase', 'rescue') then amount < 0 and game_at is null
    when type = 'adjustment' then amount <> 0 and game_at is null
    else false
  end);

create table public.ticket_rescues (
  ticket_id uuid primary key references public.tickets (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  payout integer not null check (payout > 0),
  created_at timestamptz not null default now()
);
create index ticket_rescues_user_idx on public.ticket_rescues (user_id, created_at);

alter table public.ticket_rescues enable row level security;
revoke all on table public.ticket_rescues from public, anon, authenticated, service_role;

-- How the ticket stands: null when it cannot be rescued, or
-- {"status", "payout", "price", "balance", "ends_at", "next_at"} with
--   waiting     one tip is lost, others are still open ("payout" is null)
--   available
--   month_used  "next_at" tells when the next one can be asked for
--   used        "payout" is what it gave
create function public.ticket_rescue_state(p_ticket public.tickets)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_payout integer;
  v_open integer;
  v_lost integer;
  v_count integer;
  v_ends_at timestamptz;
  v_next_at timestamptz;
begin
  select r.payout into v_payout from public.ticket_rescues r where r.ticket_id = p_ticket.id;
  if found then
    return jsonb_build_object('status', 'used', 'payout', v_payout);
  end if;
  if p_ticket.status is distinct from 'lost' then
    return null;
  end if;

  select count(*), count(*) filter (where t.status = 'lost'), count(*) filter (where t.status = 'open'),
         max(f.kickoff_at) + make_interval(days => public.app_setting('ticket_rescue_days')),
         -- The lost tip counts like a void one. Never less than the stake.
         least(
           greatest(
             floor(p_ticket.stake * coalesce(
               public.numeric_product(t.odds) filter (where t.status = 'won'), 1)),
             p_ticket.stake),
           p_ticket.payout_max,
           public.app_setting('ticket_rescue_max_payout'))
    into v_count, v_lost, v_open, v_ends_at, v_payout
    from public.ticket_tips t
    join public.fixtures f on f.id = t.fixture_id
   where t.ticket_id = p_ticket.id;
  if v_lost <> 1 or v_count < public.app_setting('ticket_rescue_min_tips')
     or (v_open = 0 and now() >= v_ends_at) then
    return null;
  end if;

  select b.ends_at into v_next_at
    from public.period_bounds('month', now()) b
   where (select count(*) from public.ticket_rescues r
           where r.user_id = p_ticket.user_id and r.created_at >= b.starts_at)
         >= public.app_setting('ticket_rescues_per_month');
  return jsonb_build_object(
    'status', case when v_open > 0 then 'waiting' when v_next_at is not null then 'month_used' else 'available' end,
    'payout', case when v_open = 0 then v_payout end,
    'price', public.app_setting('ticket_rescue_price'),
    'balance', public.shop_balance(p_ticket.user_id),
    'ends_at', case when v_open = 0 then v_ends_at end,
    'next_at', v_next_at);
end;
$$;

-- Null while switched off, for somebody else's ticket, and for one that cannot be
-- rescued.
create function public.get_ticket_rescue(p_ticket_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_ticket public.tickets;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not public.setting_on_for('shop_enabled', v_user_id)
     or not public.setting_on_for('ticket_rescue_enabled', v_user_id) then
    return null;
  end if;
  select * into v_ticket from public.tickets where id = p_ticket_id and user_id = v_user_id;
  if not found then
    return null;
  end if;
  perform public.award_shop_points(v_user_id);
  return public.ticket_rescue_state(v_ticket);
end;
$$;

-- p_price is the price the user saw.
--
-- Returns {"status": "rescued", "payout"} or {"status": "rejected", "reason"}
-- with not_available, price_changed or not_enough. Repeating it is safe: a
-- rescued ticket answers the same again.
create function public.rescue_ticket(p_ticket_id uuid, p_price integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_state jsonb;
  v_payout integer;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  -- One at a time, so that two requests cannot both be the first of the month.
  perform public.lock_shop_points(v_user_id);
  v_state := public.get_ticket_rescue(p_ticket_id);
  if v_state ->> 'status' = 'used' then
    return jsonb_build_object('status', 'rescued', 'payout', v_state -> 'payout');
  end if;
  if v_state ->> 'status' is distinct from 'available' then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_available');
  end if;
  if (v_state ->> 'price')::integer is distinct from p_price then
    return jsonb_build_object('status', 'rejected', 'reason', 'price_changed');
  end if;
  if (v_state ->> 'balance')::integer < p_price then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_enough');
  end if;

  v_payout := (v_state ->> 'payout')::integer;
  insert into public.ticket_rescues (ticket_id, user_id, payout) values (p_ticket_id, v_user_id, v_payout);
  perform public.post_shop_points(v_user_id, 'rescue', -p_price, p_ticket_id::text);
  perform public.post_coin_transaction(v_user_id, 'rescue', v_payout, p_ticket_id::text);
  return jsonb_build_object('status', 'rescued', 'payout', v_payout);
end;
$$;

revoke all on function
  public.ticket_rescue_state(public.tickets),
  public.get_ticket_rescue(uuid),
  public.rescue_ticket(uuid, integer)
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_ticket_rescue(uuid),
  public.rescue_ticket(uuid, integer)
  to authenticated;
