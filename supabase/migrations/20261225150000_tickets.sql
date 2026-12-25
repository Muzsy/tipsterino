-- Tickets: submitting a bet slip and reading one's own tickets.
-- Contract is verified by supabase/sql_checks/tickets_checks.sql.
--
-- Clients have no privilege on the tables. They submit through submit_ticket()
-- and read through list_tickets() and get_ticket(). The user always comes from
-- the session and the odds from public.odds.

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
create table public.tickets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  request_id uuid not null,
  stake integer not null check (stake > 0),
  total_odds numeric not null check (total_odds > 1),
  potential_payout integer not null check (potential_payout > 0),
  -- Rules at the time of submission; later setting changes do not apply.
  payout_max integer not null,
  postponed_wait_hours integer not null,
  status text not null default 'open'
    check (status in ('open', 'won', 'lost', 'refunded')),
  payout integer,
  created_at timestamptz not null default now(),
  settled_at timestamptz,
  constraint tickets_request_unique unique (user_id, request_id),
  constraint tickets_settled_fields check (
    case status
      when 'open' then payout is null and settled_at is null
      when 'lost' then payout is not null and payout = 0 and settled_at is not null
      else payout is not null and payout > 0 and settled_at is not null
    end
  )
);

comment on column public.tickets.request_id is
  'Chosen by the app. Repeating a request returns the ticket it created.';
comment on column public.tickets.total_odds is
  'Unrounded product of the odds of the tips.';
comment on column public.tickets.payout is
  'Credited amount: winnings, 0 when lost, the stake when refunded.';

create index tickets_user_settled_idx
  on public.tickets (user_id, settled_at desc, id desc);

create table public.ticket_tips (
  ticket_id uuid not null references public.tickets (id) on delete cascade,
  fixture_id bigint not null references public.fixtures (id),
  outcome text not null check (outcome in ('home', 'draw', 'away')),
  odds numeric(8, 2) not null check (odds > 1),
  original_kickoff_at timestamptz not null,
  status text not null default 'open'
    check (status in ('open', 'won', 'lost', 'void')),
  primary key (ticket_id, fixture_id)
);

comment on column public.ticket_tips.odds is 'Odds fixed at submission.';
comment on column public.ticket_tips.original_kickoff_at is
  'Kickoff at submission. The wait for a postponed match is counted from this.';

create index ticket_tips_fixture_id_idx on public.ticket_tips (fixture_id);

alter table public.tickets enable row level security;
alter table public.ticket_tips enable row level security;

revoke all on table public.tickets, public.ticket_tips
  from public, anon, authenticated, service_role;
grant select on table public.tickets, public.ticket_tips to service_role;

-- ---------------------------------------------------------------------------
-- Reading
-- ---------------------------------------------------------------------------

-- What the app sees of a ticket. Kickoffs are the current ones.
create function public.ticket_to_json(p_ticket public.tickets)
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
    'total_odds', p_ticket.total_odds,
    'potential_payout', p_ticket.potential_payout,
    'payout', p_ticket.payout,
    'created_at', p_ticket.created_at,
    'settled_at', p_ticket.settled_at,
    'next_kickoff_at', coalesce(
      min(f.kickoff_at) filter (where t.status = 'open'),
      min(f.kickoff_at)
    ),
    'tips', jsonb_agg(
      jsonb_build_object(
        'fixture_id', f.id,
        'league_name', l.name,
        'home_team', f.home_team,
        'away_team', f.away_team,
        'kickoff_at', f.kickoff_at,
        'outcome', t.outcome,
        'odds', t.odds,
        'status', t.status
      )
      order by f.kickoff_at, f.id
    )
  )
  from public.ticket_tips t
  join public.fixtures f on f.id = t.fixture_id
  join public.leagues l on l.id = f.league_id
  where t.ticket_id = p_ticket.id;
$$;

-- The caller's tickets, one page at a time. Open ones by the next kickoff,
-- settled ones by the newest settlement. The next page starts after the sort
-- time and id of the last loaded ticket.
create function public.list_tickets(
  p_settled boolean,
  p_limit integer default 20,
  p_after_at timestamptz default null,
  p_after_id uuid default null
)
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_limit integer := least(greatest(coalesce(p_limit, 20), 1), 100);
begin
  if p_settled then
    return query
      select public.ticket_to_json(t)
        from public.tickets t
       where t.user_id = auth.uid()
         and t.status <> 'open'
         and (p_after_at is null or (t.settled_at, t.id) < (p_after_at, p_after_id))
       order by t.settled_at desc, t.id desc
       limit v_limit;
  else
    return query
      select o.ticket
        from (
          select t.id, public.ticket_to_json(t) as ticket
            from public.tickets t
           where t.user_id = auth.uid()
             and t.status = 'open'
        ) o
        cross join lateral (
          select (o.ticket ->> 'next_kickoff_at')::timestamptz as kickoff_at
        ) k
       where p_after_at is null or (k.kickoff_at, o.id) > (p_after_at, p_after_id)
       order by k.kickoff_at, o.id
       limit v_limit;
  end if;
end;
$$;

-- Null when the ticket does not exist or belongs to someone else.
create function public.get_ticket(p_ticket_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public.ticket_to_json(t)
    from public.tickets t
   where t.id = p_ticket_id
     and t.user_id = auth.uid();
$$;

-- ---------------------------------------------------------------------------
-- Submitting
-- ---------------------------------------------------------------------------

-- p_tips: [{"fixture_id": 1, "outcome": "home", "odds": 1.85}, ...], where odds
-- is what the user saw and approved. It is only compared with the current odds.
--
-- Returns {"status": "accepted", "ticket": {...}} or
-- {"status": "rejected", "reason": ..., ...}. Reasons and their extra fields:
--   no_tips
--   too_many_tips         limit
--   duplicate_fixture
--   stake_out_of_range    min, max
--   tips_unavailable      tips: [{fixture_id, problem, odds}], problem being
--                         closed, odds_stale or odds_changed (odds = new value)
--   insufficient_balance  balance
-- A call the app never makes (unknown fields, wrong types) raises 22023, a
-- request id reused with other content raises TC003.
create function public.submit_ticket(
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
           o.updated_at as odds_updated_at
      from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text, odds numeric)
      left join public.fixtures f on f.id = s.fixture_id
      left join public.leagues l on l.id = f.league_id
      left join public.odds o on o.fixture_id = f.id
  loop
    v_problem := case
      when v_tip.is_open is not true then 'closed'
      when v_tip.current_odds is null
        or v_now >= v_tip.odds_updated_at + v_odds_max_age then 'odds_stale'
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

  -- The ticket and the stake are written together: a failed stake undoes both.
  begin
    insert into public.tickets
      (user_id, request_id, stake, total_odds, potential_payout,
       payout_max, postponed_wait_hours)
    values
      (v_user_id, p_request_id, p_stake, v_total_odds,
       least(floor(p_stake * v_total_odds), v_payout_max)::integer,
       v_payout_max, public.app_setting('postponed_wait_hours'))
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

revoke all on function public.ticket_to_json(public.tickets)
  from public, anon, authenticated, service_role;
revoke all on function public.list_tickets(boolean, integer, timestamptz, uuid)
  from public, anon, authenticated, service_role;
revoke all on function public.get_ticket(uuid)
  from public, anon, authenticated, service_role;
revoke all on function public.submit_ticket(uuid, integer, jsonb)
  from public, anon, authenticated, service_role;
grant execute on function public.list_tickets(boolean, integer, timestamptz, uuid)
  to authenticated;
grant execute on function public.get_ticket(uuid) to authenticated;
grant execute on function public.submit_ticket(uuid, integer, jsonb) to authenticated;
