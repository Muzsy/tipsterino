-- A winning ticket always brings a profit.
-- Contract is verified by supabase/sql_checks/tickets_checks.sql and
-- ticket_settlement_checks.sql.
--
-- Payouts are rounded down, so 10 x 1.08 paid back only the stake. A ticket is
-- now accepted from the stake that wins at least 1 TippCoin at its odds. Void
-- tips can still lower the odds afterwards; then the ticket pays the stake and
-- the promised profit.

alter table public.tickets
  add column min_profit integer not null default 0 check (min_profit >= 0);

comment on column public.tickets.min_profit is
  'Least profit when won, fixed at submission. 0 on tickets from before the rule.';

-- The refusal is the existing stake_out_of_range with a higher min, which app
-- versions from before this rule show correctly too.
create or replace function public.submit_ticket(
  p_request_id uuid,
  p_stake integer,
  p_tips jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_ticket public.tickets;
  v_count integer;
  v_limit integer := public.app_setting('ticket_max_tips');
  v_stake_min integer := public.app_setting('stake_min');
  v_stake_max integer := public.app_setting('stake_max');
  v_payout_max integer := public.app_setting('payout_max');
  v_close_before interval := make_interval(mins => public.app_setting('bet_close_minutes'));
  v_odds_max_age interval := make_interval(hours => public.app_setting('odds_stale_hours'));
  v_now timestamptz;
  v_tip record;
  v_problem text;
  v_balance integer;
  v_problems jsonb := '[]'::jsonb;
  v_total_odds numeric := 1;
  v_min_profit constant integer := 1;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;

  if p_request_id is null or p_stake is null
     or jsonb_typeof(p_tips) is distinct from 'array' then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  if exists (
    select 1
      from jsonb_array_elements(p_tips) as tip
     where jsonb_typeof(tip) <> 'object'
        or tip - array['fixture_id', 'outcome', 'odds'] <> '{}'::jsonb
        or jsonb_typeof(tip -> 'fixture_id') is distinct from 'number'
        or tip ->> 'fixture_id' !~ '^-?[0-9]{1,18}$'
        or jsonb_typeof(tip -> 'odds') is distinct from 'number'
        or coalesce(tip ->> 'outcome', '') not in ('home', 'draw', 'away')
  ) then
    raise exception 'invalid_request' using errcode = '22023';
  end if;

  -- One submission per user at a time, so a repeated request waits for the
  -- first one and then finds its ticket.
  perform pg_advisory_xact_lock(hashtext('submit_ticket'), hashtext(v_user_id::text));

  select * into v_ticket
    from public.tickets
   where user_id = v_user_id and request_id = p_request_id;
  if found then
    if v_ticket.stake <> p_stake
       or exists (
         select fixture_id, outcome, odds
           from public.ticket_tips where ticket_id = v_ticket.id
         except
         select (tip ->> 'fixture_id')::bigint, tip ->> 'outcome', (tip ->> 'odds')::numeric
           from jsonb_array_elements(p_tips) as tip
       )
       or jsonb_array_length(p_tips)
          <> (select count(*) from public.ticket_tips where ticket_id = v_ticket.id)
    then
      raise exception 'request_id_reused' using errcode = 'TC003';
    end if;
    return jsonb_build_object(
      'status', 'accepted', 'ticket', public.ticket_to_json(v_ticket));
  end if;

  v_count := jsonb_array_length(p_tips);
  if v_count = 0 then
    return jsonb_build_object('status', 'rejected', 'reason', 'no_tips');
  end if;
  if v_count > v_limit then
    return jsonb_build_object(
      'status', 'rejected', 'reason', 'too_many_tips', 'limit', v_limit);
  end if;
  if v_count <> (select count(distinct (tip ->> 'fixture_id')::bigint)
                   from jsonb_array_elements(p_tips) as tip) then
    return jsonb_build_object('status', 'rejected', 'reason', 'duplicate_fixture');
  end if;
  if p_stake not between v_stake_min and v_stake_max then
    return jsonb_build_object(
      'status', 'rejected', 'reason', 'stake_out_of_range',
      'min', v_stake_min, 'max', v_stake_max);
  end if;

  -- Read after the lock, so waiting cannot carry a request past the closing time.
  v_now := clock_timestamp();
  for v_tip in
    select f.id is not null and l.is_enabled and f.status = 'NS'
             and v_now < f.kickoff_at - v_close_before as is_open,
           s.fixture_id,
           s.odds as seen_odds,
           case s.outcome when 'home' then o.home when 'draw' then o.draw else o.away end
             as current_odds,
           o.synced_at as odds_synced_at
      from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text, odds numeric)
      left join public.fixtures f on f.id = s.fixture_id
      left join public.leagues l on l.id = f.league_id
      left join public.odds o on o.fixture_id = f.id
  loop
    v_problem := case
      when v_tip.is_open is not true then 'closed'
      when v_tip.current_odds is null
        or v_now >= v_tip.odds_synced_at + v_odds_max_age then 'odds_stale'
      when v_tip.current_odds <> v_tip.seen_odds then 'odds_changed'
    end;
    if v_problem is null then
      v_total_odds := v_total_odds * v_tip.current_odds;
    else
      v_problems := v_problems || jsonb_build_object(
        'fixture_id', v_tip.fixture_id,
        'problem', v_problem,
        'odds', case when v_problem = 'odds_changed' then v_tip.current_odds end);
    end if;
  end loop;

  if v_problems <> '[]'::jsonb then
    return jsonb_build_object(
      'status', 'rejected', 'reason', 'tips_unavailable', 'tips', v_problems);
  end if;

  -- Rounding down would swallow the profit of a small stake on low odds. The
  -- stake has to be higher then; rounding up would overpay such tickets.
  if floor(p_stake * v_total_odds) < p_stake + v_min_profit then
    return jsonb_build_object(
      'status', 'rejected', 'reason', 'stake_out_of_range',
      'min', greatest(v_stake_min, ceil(v_min_profit / (v_total_odds - 1)))::integer,
      'max', v_stake_max);
  end if;

  -- The ticket and the stake are written together: a failed stake undoes both.
  begin
    insert into public.tickets
      (user_id, request_id, stake, total_odds, potential_payout,
       payout_max, postponed_wait_hours, min_profit)
    values
      (v_user_id, p_request_id, p_stake, v_total_odds,
       least(floor(p_stake * v_total_odds), v_payout_max)::integer,
       v_payout_max, public.app_setting('postponed_wait_hours'), v_min_profit)
    returning * into v_ticket;

    -- The approved odds were just found equal to the current ones.
    insert into public.ticket_tips
      (ticket_id, fixture_id, outcome, odds, original_kickoff_at)
    select v_ticket.id, s.fixture_id, s.outcome, s.odds, f.kickoff_at
      from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text, odds numeric)
      join public.fixtures f on f.id = s.fixture_id;

    perform public.post_coin_transaction(
      v_user_id, 'stake', -p_stake, v_ticket.id::text);
  exception when sqlstate 'TC001' then
    select tippcoins into v_balance from public.user_stats where user_id = v_user_id;
    return jsonb_build_object(
      'status', 'rejected', 'reason', 'insufficient_balance',
      'balance', coalesce(v_balance, 0));
  end;

  return jsonb_build_object(
    'status', 'accepted', 'ticket', public.ticket_to_json(v_ticket));
end;
$$;

create or replace function public.settle_tickets()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ticket_id uuid;
  v_ticket public.tickets;
  v_status text;
  v_payout integer;
  v_settled integer := 0;
  v_failed integer := 0;
begin
  perform pg_advisory_xact_lock(hashtext('settle_tickets'));

  for v_ticket_id in
    select distinct t.ticket_id
      from public.ticket_tips t
      join public.fixtures f on f.id = t.fixture_id
      join public.tickets k on k.id = t.ticket_id
     where t.status = 'open'
       and public.tip_result(t, f, k.postponed_wait_hours) is not null
  loop
    begin
      select * into strict v_ticket
        from public.tickets where id = v_ticket_id for update;

      update public.ticket_tips t
         set status = public.tip_result(t, f, v_ticket.postponed_wait_hours)
        from public.fixtures f
       where f.id = t.fixture_id
         and t.ticket_id = v_ticket_id
         and t.status = 'open'
         and public.tip_result(t, f, v_ticket.postponed_wait_hours) is not null;

      if v_ticket.status <> 'open' then
        continue;
      end if;

      select case
               when bool_or(status = 'lost') then 'lost'
               when bool_or(status = 'open') then null
               when bool_or(status = 'won') then 'won'
               else 'refunded'
             end,
             least(
               greatest(
                 floor(v_ticket.stake * public.numeric_product(odds) filter (where status = 'won')),
                 v_ticket.stake + v_ticket.min_profit
               ),
               v_ticket.payout_max
             )::integer
        into v_status, v_payout
        from public.ticket_tips
       where ticket_id = v_ticket_id;

      if v_status is null then
        continue;
      end if;
      v_payout := case v_status
        when 'won' then v_payout when 'refunded' then v_ticket.stake else 0 end;

      update public.tickets
         set status = v_status, payout = v_payout, settled_at = now()
       where id = v_ticket_id;

      if v_payout > 0 then
        perform public.post_coin_transaction(
          v_ticket.user_id,
          case v_status when 'won' then 'payout' else 'refund' end,
          v_payout,
          v_ticket_id::text);
      end if;

      insert into public.user_events (user_id, type, code, amount, payload)
      values (v_ticket.user_id, 'ticket_settled', v_status, v_payout,
              jsonb_build_object('ticket_id', v_ticket_id));

      v_settled := v_settled + 1;
    exception when others then
      v_failed := v_failed + 1;
      raise warning 'ticket % was not settled: % (%)', v_ticket_id, sqlerrm, sqlstate;
    end;
  end loop;

  return jsonb_build_object('settled', v_settled, 'failed', v_failed);
end;
$$;

create or replace function public.ticket_to_json(p_ticket public.tickets)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', p_ticket.id,
    'status', p_ticket.status,
    'stake', p_ticket.stake,
    'total_odds', o.total_odds,
    'potential_payout', least(
      greatest(
        floor(p_ticket.stake * o.total_odds),
        -- With every tip void the stake comes back, without a profit.
        p_ticket.stake + case when o.total_odds > 1 then p_ticket.min_profit else 0 end
      ),
      p_ticket.payout_max),
    'payout', p_ticket.payout,
    'created_at', p_ticket.created_at,
    'settled_at', p_ticket.settled_at,
    'next_kickoff_at', o.next_kickoff_at,
    'tips', o.tips
  )
  from (
    select
      -- A void tip counts with odds of 1.00.
      coalesce(public.numeric_product(t.odds) filter (where t.status <> 'void'), 1) as total_odds,
      coalesce(
        min(f.kickoff_at) filter (where t.status = 'open'),
        min(f.kickoff_at)
      ) as next_kickoff_at,
      jsonb_agg(
        jsonb_build_object(
          'fixture_id', f.id,
          'league_name', l.name,
          'home_team', f.home_team,
          'away_team', f.away_team,
          'kickoff_at', f.kickoff_at,
          'outcome', t.outcome,
          'odds', t.odds,
          'status', t.status,
          'home_goals', f.home_goals,
          'away_goals', f.away_goals
        )
        order by f.kickoff_at, f.id
      ) as tips
    from public.ticket_tips t
    join public.fixtures f on f.id = t.fixture_id
    join public.leagues l on l.id = f.league_id
    where t.ticket_id = p_ticket.id
  ) o;
$$;
