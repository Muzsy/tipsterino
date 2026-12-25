-- Ticket settlement: results, closing tickets, payouts, alerts.
-- Contract is verified by supabase/sql_checks/ticket_settlement_checks.sql.
--
-- Three independent jobs: sync-results downloads results, settle-tickets closes
-- tickets from the stored results, settlement-alerts reports what got stuck.
-- See docs/core_logic/ticket_settlement.md.

-- ---------------------------------------------------------------------------
-- Results
-- ---------------------------------------------------------------------------
alter table public.fixtures
  add column home_goals smallint check (home_goals >= 0),
  add column away_goals smallint check (away_goals >= 0),
  add column result_requested_at timestamptz,
  add constraint fixtures_goals_together
    check ((home_goals is null) = (away_goals is null));

comment on column public.fixtures.home_goals is
  'Result of regular time, without extra time. Set only once the match is over.';
comment on column public.fixtures.away_goals is
  'Result of regular time, without extra time. Set only once the match is over.';

comment on column public.fixtures.result_requested_at is
  'When the result was last asked for, successfully or not.';

create index ticket_tips_open_idx on public.ticket_tips (fixture_id)
  where status = 'open';

-- Matches whose result a tip is waiting for and which should be asked about now,
-- also in disabled leagues. API calls are limited per day, so the first question
-- comes 110 minutes after kickoff, and the longer the match keeps us waiting, the
-- rarer the next ones get: from every 10 minutes to every 3 hours. A postponed
-- match is followed from its original kickoff, because the wait is counted from
-- there, and is asked about once more right after the wait ran out.
create function public.fixtures_due_for_result()
returns setof bigint
language sql
stable
security definer
set search_path = ''
as $$
  select w.id
    from (
      select f.id,
             f.kickoff_at,
             greatest(f.synced_at, f.result_requested_at) as checked_at,
             least(f.kickoff_at, min(t.original_kickoff_at)) + interval '110 minutes' as due_from,
             min(t.original_kickoff_at + make_interval(hours => k.postponed_wait_hours)) as deadline
        from public.fixtures f
        join public.ticket_tips t on t.fixture_id = f.id and t.status = 'open'
        join public.tickets k on k.id = t.ticket_id
       group by f.id
    ) w
   where w.due_from <= now()
     and (
       w.checked_at <= now() - greatest(
         interval '10 minutes', least(interval '3 hours', (now() - w.due_from) / 6))
       or (w.deadline <= now() and w.checked_at < w.deadline)
     )
   order by w.kickoff_at, w.id;
$$;

-- The same matches for the Edge Function. Marks them as asked about, so that a
-- failing source is not asked more often either.
create function public.fixtures_awaiting_result()
returns setof bigint
language sql
security definer
set search_path = ''
as $$
  update public.fixtures
     set result_requested_at = now()
   where id in (select public.fixtures_due_for_result())
  returning id;
$$;

-- ---------------------------------------------------------------------------
-- Rules
-- ---------------------------------------------------------------------------
create aggregate public.numeric_product(numeric) (
  sfunc = pg_catalog.numeric_mul,
  stype = numeric,
  initcond = '1'
);

-- What the match decides about a tip: won, lost, void, or null while undecided.
create function public.tip_result(
  p_tip public.ticket_tips,
  p_fixture public.fixtures,
  p_wait_hours integer
)
returns text
language sql
stable
set search_path = ''
as $$
  select case
    -- Cancelled, technical loss, walkover: not decided on the pitch.
    when p_fixture.status in ('CANC', 'AWD', 'WO') then 'void'
    when p_fixture.status in ('FT', 'AET', 'PEN')
      and p_fixture.home_goals is not null
      and p_fixture.kickoff_at < d.deadline
      then case
        when p_tip.outcome = case sign(p_fixture.home_goals - p_fixture.away_goals)
          when 1 then 'home' when 0 then 'draw' else 'away' end
        then 'won' else 'lost'
      end
    -- Void only if the source still had no result after the deadline. An outage
    -- of the source must not void anything.
    when p_fixture.synced_at >= d.deadline then 'void'
  end
  from (select p_tip.original_kickoff_at + make_interval(hours => p_wait_hours)) as d(deadline);
$$;

-- ---------------------------------------------------------------------------
-- Settlement
-- ---------------------------------------------------------------------------

-- Closes every tip and ticket that the stored results decide. A ticket is lost
-- at its first lost tip; its other tips are still filled in later. The tips, the
-- ticket, the payout and the notification of one ticket succeed or fail
-- together, and a failing ticket does not stop the others. Safe to repeat.
create function public.settle_tickets()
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
               floor(v_ticket.stake * public.numeric_product(odds) filter (where status = 'won')),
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

-- ---------------------------------------------------------------------------
-- The app sees results, and odds without the void tips
-- ---------------------------------------------------------------------------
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
    'potential_payout', least(floor(p_ticket.stake * o.total_odds), p_ticket.payout_max),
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

-- ---------------------------------------------------------------------------
-- Alerts
-- ---------------------------------------------------------------------------

-- Matches that keep tips open for too long. A row disappears once it is solved.
create table public.settlement_alerts (
  fixture_id bigint primary key references public.fixtures (id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.settlement_alerts enable row level security;
revoke all on table public.settlement_alerts
  from public, anon, authenticated, service_role;
grant select on table public.settlement_alerts to service_role;

-- Overdue: 6 hours after the expected end (kickoff + 2 hours), or an hour after
-- the wait for a postponed or interrupted match ran out. New alerts are sent to
-- the Vault address settlement_alert_url, if there is one. Returns their number.
create function public.update_settlement_alerts()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_overdue bigint[];
  v_new integer;
  v_url text;
  v_text text;
begin
  select coalesce(array_agg(distinct f.id), '{}') into v_overdue
    from public.ticket_tips t
    join public.fixtures f on f.id = t.fixture_id
    join public.tickets k on k.id = t.ticket_id
   where t.status = 'open'
     and now() > least(
       case when f.status not in ('PST', 'SUSP', 'INT', 'ABD', 'TBD')
         then f.kickoff_at + interval '8 hours' end,
       t.original_kickoff_at + make_interval(hours => k.postponed_wait_hours + 1)
     );

  delete from public.settlement_alerts where fixture_id <> all (v_overdue);
  insert into public.settlement_alerts (fixture_id)
    select unnest(v_overdue)
    on conflict do nothing;
  get diagnostics v_new = row_count;

  if v_new > 0 then
    v_text := format(
      'Tipsterino: %s new match(es) without a result keep tickets open. See settlement_alerts.',
      v_new);
    raise warning '%', v_text;
    select decrypted_secret into v_url
      from vault.decrypted_secrets where name = 'settlement_alert_url';
    if v_url is not null then
      -- Slack reads "text", Discord reads "content".
      perform net.http_post(
        url := v_url,
        headers := '{"Content-Type": "application/json"}'::jsonb,
        body := jsonb_build_object('text', v_text, 'content', v_text));
    end if;
  end if;

  return v_new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Schedule
-- ---------------------------------------------------------------------------

-- Both syncs call the same Edge Function with the same Vault settings.
create function public.call_sync_function(p_body jsonb)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_secret text;
begin
  select decrypted_secret into v_url
    from vault.decrypted_secrets where name = 'fixtures_sync_url';
  select decrypted_secret into v_secret
    from vault.decrypted_secrets where name = 'fixtures_sync_secret';

  if v_url is null or v_secret is null then
    return null;
  end if;

  return net.http_post(
    url := v_url,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-sync-secret', v_secret
    ),
    body := p_body,
    timeout_milliseconds := 120000
  );
end;
$$;

create or replace function public.trigger_fixtures_sync()
returns bigint
language sql
security definer
set search_path = ''
as $$
  select public.call_sync_function('{}');
$$;

-- Null, without a call, when no match should be asked about now.
create function public.trigger_results_sync()
returns bigint
language sql
security definer
set search_path = ''
as $$
  select public.call_sync_function('{"task": "results"}')
   where exists (select 1 from public.fixtures_due_for_result());
$$;

revoke all on function public.fixtures_due_for_result()
  from public, anon, authenticated, service_role;
revoke all on function public.fixtures_awaiting_result()
  from public, anon, authenticated, service_role;
revoke all on function public.numeric_product(numeric)
  from public, anon, authenticated, service_role;
revoke all on function public.tip_result(public.ticket_tips, public.fixtures, integer)
  from public, anon, authenticated, service_role;
revoke all on function public.settle_tickets()
  from public, anon, authenticated, service_role;
revoke all on function public.update_settlement_alerts()
  from public, anon, authenticated, service_role;
revoke all on function public.call_sync_function(jsonb)
  from public, anon, authenticated, service_role;
revoke all on function public.trigger_results_sync()
  from public, anon, authenticated, service_role;
grant execute on function public.fixtures_awaiting_result() to service_role;

-- Settling runs two minutes after each download, so a result pays out in time
-- even if one download fails.
select cron.schedule('sync-results', '*/5 * * * *', 'select public.trigger_results_sync()');
select cron.schedule('settle-tickets', '2-59/5 * * * *', 'select public.settle_tickets()');
select cron.schedule('settlement-alerts', '*/15 * * * *', 'select public.update_settlement_alerts()');
