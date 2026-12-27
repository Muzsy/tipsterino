-- Odds go stale when the source stops confirming them, not when their price has
-- not moved for a while.
--
-- API-Football steps the "update" time of the odds rarely: most coming matches had
-- odds older than odds_stale_hours that were still the current ones. Every successful
-- download writes odds.synced_at, so the age is measured from that. When the download
-- stops, or the source drops the odds of a match, betting still closes.
--
-- The functions below differ from their previous version only in that column.

comment on column public.odds.updated_at is
  'When the source last changed the odds. Shown to the users; says nothing about staleness.';
comment on column public.odds.synced_at is
  'When the source last confirmed the odds. Staleness (odds_stale_hours) is measured from this.';

-- ---------------------------------------------------------------------------
-- Match list
-- ---------------------------------------------------------------------------
create or replace function public.list_upcoming_fixtures()
returns table (
  fixture_id bigint,
  league_id integer,
  league_name text,
  league_sort_order integer,
  kickoff_at timestamptz,
  betting_closes_at timestamptz,
  home_team text,
  away_team text,
  odds_home numeric,
  odds_draw numeric,
  odds_away numeric,
  odds_updated_at timestamptz,
  odds_expire_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  with rules as materialized (
    select
      make_interval(mins => public.app_setting('bet_close_minutes')) as close_before,
      make_interval(hours => public.app_setting('odds_stale_hours')) as odds_max_age
  )
  select
    f.id,
    l.id,
    l.name,
    l.sort_order,
    f.kickoff_at,
    f.kickoff_at - r.close_before,
    f.home_team,
    f.away_team,
    o.home,
    o.draw,
    o.away,
    o.updated_at,
    o.synced_at + r.odds_max_age
  from rules r
  cross join public.fixtures f
  join public.leagues l on l.id = f.league_id and l.is_enabled
  left join public.odds o on o.fixture_id = f.id
  where f.status = 'NS'
    and f.kickoff_at > now()
    and f.kickoff_at < now() + interval '7 days'
  order by f.kickoff_at, l.sort_order, f.id;
$$;

-- ---------------------------------------------------------------------------
-- Tickets
-- ---------------------------------------------------------------------------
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

-- ---------------------------------------------------------------------------
-- Challenges
-- ---------------------------------------------------------------------------
create or replace function public.create_challenge(p_request_id uuid, p_friend_id uuid, p_tips jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_challenge public.challenges;
  v_count integer;
  v_min integer := public.app_setting('challenge_min_matches');
  v_max integer := public.app_setting('challenge_max_matches');
  v_limit integer := public.app_setting('challenges_per_day');
  v_now timestamptz;
  v_closed jsonb;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_request_id is null or p_friend_id is null then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  perform public.check_challenge_tips(p_tips);

  -- One at a time per user, so a repeated request finds what the first created.
  perform pg_advisory_xact_lock(hashtext('create_challenge'), hashtext(v_user_id::text));
  select * into v_challenge
    from public.challenges where created_by = v_user_id and request_id = p_request_id;
  if found then
    return jsonb_build_object(
      'status', 'created', 'challenge', public.challenge_to_json(v_challenge, v_user_id));
  end if;

  v_count := jsonb_array_length(p_tips);
  if v_count not between v_min and v_max then
    return jsonb_build_object(
      'status', 'rejected', 'reason', 'wrong_match_count', 'min', v_min, 'max', v_max);
  end if;
  if v_count <> (select count(distinct (tip ->> 'fixture_id')::bigint)
                   from jsonb_array_elements(p_tips) as tip) then
    return jsonb_build_object('status', 'rejected', 'reason', 'duplicate_fixture');
  end if;

  -- A block at the same moment either comes first and ends the friendship, or
  -- waits and then deletes the challenge.
  perform public.lock_user_pair(v_user_id, p_friend_id);
  if not exists (
    select 1 from public.friends f
     where f.status = 'accepted'
       and ((f.user_id = v_user_id and f.friend_id = p_friend_id)
         or (f.user_id = p_friend_id and f.friend_id = v_user_id))
  ) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_friends');
  end if;

  if (select count(*) from public.challenges
       where created_by = v_user_id and created_at > now() - interval '24 hours') >= v_limit then
    return jsonb_build_object(
      'status', 'rejected', 'reason', 'too_many_challenges', 'limit', v_limit);
  end if;

  -- The same matches as on a ticket. Read after the locks.
  v_now := clock_timestamp();
  select jsonb_agg(s.fixture_id) into v_closed
    from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text)
    left join public.fixtures f on f.id = s.fixture_id
    left join public.leagues l on l.id = f.league_id
    left join public.odds o on o.fixture_id = f.id
   where (l.is_enabled and f.status = 'NS'
          and v_now < f.kickoff_at - make_interval(mins => public.app_setting('bet_close_minutes'))
          and v_now < o.synced_at + make_interval(hours => public.app_setting('odds_stale_hours')))
         is not true;
  if v_closed is not null then
    return jsonb_build_object(
      'status', 'rejected', 'reason', 'matches_unavailable', 'fixture_ids', v_closed);
  end if;

  insert into public.challenges (created_by, request_id, postponed_wait_hours)
  values (v_user_id, p_request_id, public.app_setting('postponed_wait_hours'))
  returning * into v_challenge;
  insert into public.challenge_participants (challenge_id, user_id, side, joined_at) values
    (v_challenge.id, v_user_id, 1, now()),
    (v_challenge.id, p_friend_id, 2, null);
  insert into public.challenge_fixtures
    (challenge_id, fixture_id, home, draw, away, original_kickoff_at)
  select v_challenge.id, f.id, o.home, o.draw, o.away, f.kickoff_at
    from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text)
    join public.fixtures f on f.id = s.fixture_id
    join public.odds o on o.fixture_id = f.id;
  insert into public.challenge_tips (challenge_id, user_id, fixture_id, outcome, submitted_at)
  select v_challenge.id, v_user_id, s.fixture_id, s.outcome, v_now
    from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text);
  perform public.add_match_questions(p_challenge_id => v_challenge.id);
  perform public.add_challenge_event(p_friend_id, 'invited', v_challenge.id);

  return jsonb_build_object(
    'status', 'created', 'challenge', public.challenge_to_json(v_challenge, v_user_id));
end;
$$;

-- ---------------------------------------------------------------------------
-- Weekly matches of the team round and of the round against the machine
-- ---------------------------------------------------------------------------
create or replace function public.week_fixtures(p_now timestamptz, p_count integer, p_min integer)
returns bigint[]
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_monday timestamp := date_trunc('week', p_now at time zone 'Europe/Budapest');
  v_friday timestamptz := (v_monday + interval '4 days') at time zone 'Europe/Budapest';
  v_fixtures bigint[];
begin
  -- The most open match of each league first, then the second ones, and so on.
  select array_agg(c.id) into v_fixtures
    from (
      select f.id
        from public.fixtures f
        join public.leagues l on l.id = f.league_id and l.is_enabled
        join public.odds o on o.fixture_id = f.id
       where f.status = 'NS'
         and f.kickoff_at >= greatest(v_friday, p_now + interval '3 hours')
         and f.kickoff_at < (v_monday + interval '7 days') at time zone 'Europe/Budapest'
         and p_now < o.synced_at + make_interval(hours => public.app_setting('odds_stale_hours'))
       order by row_number() over (partition by l.id order by least(o.home, o.draw, o.away) desc, f.id),
                l.sort_order, f.id
       limit p_count
    ) c;
  if coalesce(cardinality(v_fixtures), 0)
       < (case when p_now >= v_friday then least(p_min, p_count) else p_count end) then
    return null;
  end if;
  return v_fixtures;
end;
$$;
