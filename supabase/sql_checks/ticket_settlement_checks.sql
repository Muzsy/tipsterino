\echo 'ticket settlement checks starting...'

-- Every kind of match result closes the tickets as specified, pays exactly once
-- and notifies exactly once. Rolled back at the end.

BEGIN;

SET LOCAL search_path TO pg_catalog, public;

-- ---------------------------------------------------------------------------
-- Privileges and schedule
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_function text;
  v_role text;
BEGIN
  FOREACH v_function IN ARRAY ARRAY[
    'public.settle_tickets()', 'public.update_settlement_alerts()',
    'public.trigger_results_sync()', 'public.call_sync_function(jsonb)',
    'public.fixtures_awaiting_result()', 'public.fixtures_due_for_result()',
    'public.tip_result(public.ticket_tips, public.fixtures, integer)'
  ] LOOP
    FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
      IF has_function_privilege(v_role, v_function, 'EXECUTE') THEN
        RAISE EXCEPTION 'privileges: % can call %', v_role, v_function;
      END IF;
    END LOOP;
  END LOOP;
  IF NOT has_function_privilege('service_role', 'public.fixtures_awaiting_result()', 'EXECUTE') THEN
    RAISE EXCEPTION 'privileges: the Edge Function cannot read the awaited matches';
  END IF;

  IF has_any_column_privilege('anon', 'public.settlement_alerts', 'SELECT')
     OR has_any_column_privilege('authenticated', 'public.settlement_alerts', 'SELECT')
     OR NOT (SELECT relrowsecurity FROM pg_class WHERE oid = 'public.settlement_alerts'::regclass) THEN
    RAISE EXCEPTION 'privileges: clients can read settlement_alerts';
  END IF;

  IF (SELECT count(*) FROM cron.job WHERE active
        AND jobname IN ('sync-results', 'settle-tickets', 'settlement-alerts')) <> 3 THEN
    RAISE EXCEPTION 'schedule: a settlement job is missing';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Test data. Ticket T1 is the worked example of the specification.
-- ---------------------------------------------------------------------------
INSERT INTO auth.users (id, email_confirmed_at, raw_user_meta_data) VALUES
  ('d1000000-0000-0000-0000-00000000000a', now(), '{"nickname":"settle_test_a","avatar_key":"default","consents":["adult","terms","privacy"]}');
SELECT public.post_coin_transaction(
  'd1000000-0000-0000-0000-00000000000a', 'adjustment', 1000, 'settlement_checks', 'settlement_checks');

INSERT INTO public.leagues (id, name) VALUES (-1, 'Settlement test league');

INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
SELECT -i, -1, 2026, now() + interval '1 day', 'NS', 'Home ' || i, 'Away ' || i
  FROM generate_series(1, 20) AS i;
INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at)
SELECT -i, 7, CASE i WHEN 1 THEN 1.85 WHEN 2 THEN 2.10 ELSE 3.00 END, 3.40, 4.20, now()
  FROM generate_series(1, 20) AS i;

CREATE TEMP TABLE test_tickets (name text PRIMARY KEY, id uuid NOT NULL);

-- p_tips: {"match number": "outcome"}. All home odds are 3.00 except 1 and 2.
CREATE FUNCTION pg_temp.submit(p_name text, p_tips jsonb) RETURNS void
  LANGUAGE plpgsql AS $$
DECLARE
  v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', 'd1000000-0000-0000-0000-00000000000a', true);
  v_answer := public.submit_ticket(gen_random_uuid(), 100, (
    SELECT jsonb_agg(jsonb_build_object('fixture_id', o.fixture_id, 'outcome', t.value,
             'odds', CASE t.value WHEN 'home' THEN o.home WHEN 'draw' THEN o.draw ELSE o.away END))
      FROM jsonb_each_text(p_tips) AS t
      JOIN public.odds o ON o.fixture_id = -t.key::bigint));
  IF v_answer ->> 'status' <> 'accepted' THEN
    RAISE EXCEPTION 'setup: % was refused: %', p_name, v_answer;
  END IF;
  INSERT INTO pg_temp.test_tickets VALUES (p_name, (v_answer #>> '{ticket,id}')::uuid);
END;
$$;

-- Time passes: the match kicked off p_ago ago, for its tickets too, which were
-- submitted before that.
CREATE FUNCTION pg_temp.play(p_match integer, p_status text, p_home integer, p_away integer,
                             p_ago interval DEFAULT interval '3 hours') RETURNS void
  LANGUAGE sql AS $$
  UPDATE public.fixtures
     SET status = p_status, home_goals = p_home, away_goals = p_away,
         kickoff_at = now() - p_ago, synced_at = now()
   WHERE id = -p_match;
  UPDATE public.ticket_tips SET original_kickoff_at = now() - p_ago WHERE fixture_id = -p_match;
  UPDATE public.tickets SET created_at = least(created_at, now() - p_ago - interval '1 hour')
   WHERE id IN (SELECT ticket_id FROM public.ticket_tips WHERE fixture_id = -p_match);
$$;

CREATE FUNCTION pg_temp.expect(p_name text, p_status text, p_payout integer, p_tips text[])
  RETURNS void LANGUAGE plpgsql AS $$
DECLARE
  v_ticket public.tickets;
  v_tips text[];
  v_ledger text;
  v_events text;
  v_json jsonb;
BEGIN
  SELECT t.* INTO STRICT v_ticket
    FROM public.tickets t JOIN pg_temp.test_tickets n USING (id) WHERE n.name = p_name;
  SELECT array_agg(status ORDER BY fixture_id DESC) INTO v_tips
    FROM public.ticket_tips WHERE ticket_id = v_ticket.id;
  IF (v_ticket.status, v_ticket.payout, v_tips) IS DISTINCT FROM (p_status, p_payout, p_tips) THEN
    RAISE EXCEPTION '%: expected % % %, got % % %', p_name, p_status, p_payout, p_tips,
      v_ticket.status, v_ticket.payout, v_tips;
  END IF;

  SELECT string_agg(type || ' ' || amount, ', ') INTO v_ledger
    FROM public.coins_ledger
   WHERE reference_id = v_ticket.id::text AND type <> 'stake';
  IF v_ledger IS DISTINCT FROM (CASE p_status
       WHEN 'won' THEN 'payout ' || p_payout WHEN 'refunded' THEN 'refund ' || p_payout END) THEN
    RAISE EXCEPTION '%: wrong ledger rows: %', p_name, v_ledger;
  END IF;

  SELECT string_agg(code || ' ' || amount, ', ') INTO v_events
    FROM public.user_events
   WHERE type = 'ticket_settled' AND payload ->> 'ticket_id' = v_ticket.id::text;
  IF v_events IS DISTINCT FROM (CASE WHEN p_status <> 'open' THEN p_status || ' ' || p_payout END) THEN
    RAISE EXCEPTION '%: wrong notifications: %', p_name, v_events;
  END IF;

  -- The winnings the user sees are the winnings paid.
  v_json := public.get_ticket(v_ticket.id);
  IF p_status IN ('won', 'refunded') AND (v_json ->> 'potential_payout')::integer <> p_payout THEN
    RAISE EXCEPTION '%: the ticket shows % but paid %', p_name, v_json ->> 'potential_payout', p_payout;
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Tickets
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_answer jsonb;
  v_before bigint;
  v_id uuid;
BEGIN
  PERFORM pg_temp.submit('partly void', '{"1": "home", "2": "home", "3": "draw"}');
  PERFORM pg_temp.submit('all void', '{"2": "home", "4": "away"}');
  PERFORM pg_temp.submit('lost early', '{"3": "home", "5": "home"}');
  PERFORM pg_temp.submit('extra time', '{"6": "draw"}');
  PERFORM pg_temp.submit('waiting', '{"1": "home", "7": "home"}');
  PERFORM pg_temp.submit('failing', '{"1": "home"}');

  -- Nothing is known yet.
  v_answer := public.settle_tickets();
  IF v_answer <> '{"settled": 0, "failed": 0}' THEN
    RAISE EXCEPTION 'settle: too early: %', v_answer;
  END IF;

  PERFORM pg_temp.play(1, 'FT', 2, 1);
  PERFORM pg_temp.play(2, 'CANC', NULL, NULL);
  PERFORM pg_temp.play(3, 'FT', 0, 0);
  PERFORM pg_temp.play(4, 'AWD', NULL, NULL);
  PERFORM pg_temp.play(6, 'AET', 1, 1);

  -- A ticket that cannot be paid stays untouched and does not stop the others.
  SELECT id INTO v_id FROM pg_temp.test_tickets WHERE name = 'failing';
  INSERT INTO public.coins_ledger (user_id, type, amount, balance_after, reference_id)
    VALUES ('d1000000-0000-0000-0000-00000000000a', 'payout', 1, 401, v_id::text);
  UPDATE public.user_stats SET tippcoins = 401
   WHERE user_id = 'd1000000-0000-0000-0000-00000000000a';

  v_answer := public.settle_tickets();
  IF v_answer <> '{"settled": 4, "failed": 1}' THEN
    RAISE EXCEPTION 'settle: unexpected answer %', v_answer;
  END IF;
  IF (SELECT status FROM public.ticket_tips WHERE ticket_id = v_id) <> 'open'
     OR (SELECT status FROM public.tickets WHERE id = v_id) <> 'open' THEN
    RAISE EXCEPTION 'settle: a failed ticket was half settled';
  END IF;

  -- 100 x 1.85 x 3.40 = 629, the 2.10 tip fell out.
  PERFORM pg_temp.expect('partly void', 'won', 629, '{won,void,won}');
  PERFORM pg_temp.expect('all void', 'refunded', 100, '{void,void}');
  PERFORM pg_temp.expect('lost early', 'lost', 0, '{lost,open}');
  PERFORM pg_temp.expect('extra time', 'won', 340, '{won}');
  PERFORM pg_temp.expect('waiting', 'open', NULL, '{won,open}');

  -- Repeating pays nothing, and a corrected result reopens nothing.
  SELECT count(*) INTO v_before FROM public.coins_ledger;
  UPDATE public.fixtures SET home_goals = 0 WHERE id = -1;
  PERFORM public.settle_tickets();
  IF (SELECT count(*) FROM public.coins_ledger) <> v_before THEN
    RAISE EXCEPTION 'settle: a repeat wrote to the ledger';
  END IF;
  PERFORM pg_temp.expect('partly void', 'won', 629, '{won,void,won}');

  -- A result the source takes back stays on the tickets it decided. Without
  -- such a ticket it goes.
  UPDATE public.fixtures SET status = 'PST', home_goals = NULL, away_goals = NULL WHERE id = -1;
  IF NOT public.get_ticket((SELECT id FROM pg_temp.test_tickets WHERE name = 'partly void'))
           @> '{"tips": [{"fixture_id": -1, "home_goals": 0, "away_goals": 1}]}' THEN
    RAISE EXCEPTION 'reading: a decided result disappeared from the ticket';
  END IF;
  UPDATE public.fixtures SET status = 'FT' WHERE id = -1;
  UPDATE public.fixtures SET home_goals = 1, away_goals = 0 WHERE id = -20;
  UPDATE public.fixtures SET home_goals = NULL, away_goals = NULL WHERE id = -20;
  IF (SELECT home_goals FROM public.fixtures WHERE id = -20) IS NOT NULL THEN
    RAISE EXCEPTION 'reading: an undecided result cannot be taken back';
  END IF;

  -- The other tip of a lost ticket is filled in later, without a new notice.
  PERFORM pg_temp.play(5, 'PEN', 3, 1);
  PERFORM public.settle_tickets();
  PERFORM pg_temp.expect('lost early', 'lost', 0, '{lost,won}');
  IF NOT public.get_ticket((SELECT id FROM pg_temp.test_tickets WHERE name = 'lost early'))
           @> '{"tips": [{"fixture_id": -5, "home_goals": 3, "away_goals": 1}]}' THEN
    RAISE EXCEPTION 'reading: the result is missing from the ticket';
  END IF;

  -- The cap fixed at submission also limits the real payout.
  UPDATE public.tickets SET payout_max = 250 WHERE id = (
    SELECT id FROM pg_temp.test_tickets WHERE name = 'waiting');
  PERFORM pg_temp.play(7, 'FT', 1, 0);
  PERFORM public.settle_tickets();
  PERFORM pg_temp.expect('waiting', 'won', 250, '{won,won}');

  -- 10 x 1.08 = 10 when the other tip falls out: the promised profit is paid.
  -- A ticket from before the promise and one with only void tips get none.
  UPDATE public.odds SET home = 1.08 WHERE fixture_id = -17;
  PERFORM pg_temp.submit('low odds left', '{"17": "home", "18": "home"}');
  PERFORM pg_temp.submit('low odds, older', '{"17": "home", "18": "home"}');
  PERFORM pg_temp.submit('low odds, void', '{"18": "home"}');
  UPDATE public.tickets SET stake = 10
   WHERE id IN (SELECT id FROM pg_temp.test_tickets WHERE name LIKE 'low odds%');
  UPDATE public.tickets SET min_profit = 0
   WHERE id = (SELECT id FROM pg_temp.test_tickets WHERE name = 'low odds, older');
  PERFORM pg_temp.play(17, 'FT', 1, 0);
  PERFORM pg_temp.play(18, 'CANC', NULL, NULL);
  PERFORM public.settle_tickets();
  PERFORM pg_temp.expect('low odds left', 'won', 11, '{won,void}');
  PERFORM pg_temp.expect('low odds, older', 'won', 10, '{won,void}');
  PERFORM pg_temp.expect('low odds, void', 'refunded', 10, '{void}');
END;
$$;

-- ---------------------------------------------------------------------------
-- Matches brought forward: a tip submitted after the real kickoff is void
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_kickoff timestamptz := now() - interval '3 hours';
BEGIN
  PERFORM public.post_coin_transaction(
    'd1000000-0000-0000-0000-00000000000a', 'adjustment', 1000, 'settlement_checks 3', 'settlement_checks');
  PERFORM pg_temp.submit('late winner', '{"13": "home"}');
  PERFORM pg_temp.submit('late loser', '{"13": "away"}');
  PERFORM pg_temp.submit('late with a good one', '{"13": "home", "14": "home"}');
  PERFORM pg_temp.submit('at kickoff', '{"13": "home", "15": "home"}');
  PERFORM pg_temp.submit('just before kickoff', '{"13": "home", "16": "home"}');
  PERFORM pg_temp.play(14, 'FT', 1, 0, interval '1 hour');
  PERFORM pg_temp.play(15, 'FT', 1, 0, interval '1 hour');
  PERFORM pg_temp.play(16, 'FT', 1, 0, interval '1 hour');

  -- Match 13 started 3 hours ago, but the tickets still knew the old kickoff.
  UPDATE public.fixtures SET status = '2H', kickoff_at = v_kickoff, synced_at = now() WHERE id = -13;
  UPDATE public.tickets t
     SET created_at = v_kickoff + CASE n.name
           WHEN 'at kickoff' THEN interval '0'
           WHEN 'just before kickoff' THEN interval '-1 second'
           ELSE interval '10 minutes' END
    FROM pg_temp.test_tickets n
   WHERE n.id = t.id
     AND n.name IN ('late winner', 'late loser', 'late with a good one', 'at kickoff', 'just before kickoff');

  -- Until the match is over the source may still correct the kickoff.
  PERFORM public.settle_tickets();
  PERFORM pg_temp.expect('late winner', 'open', NULL, '{open}');

  UPDATE public.fixtures SET status = 'FT', home_goals = 2, away_goals = 0 WHERE id = -13;
  PERFORM public.settle_tickets();
  PERFORM pg_temp.expect('late winner', 'refunded', 100, '{void}');
  PERFORM pg_temp.expect('late loser', 'refunded', 100, '{void}');
  PERFORM pg_temp.expect('late with a good one', 'won', 300, '{void,won}');
  PERFORM pg_temp.expect('at kickoff', 'won', 300, '{void,won}');
  PERFORM pg_temp.expect('just before kickoff', 'won', 900, '{won,won}');
END;
$$;

-- ---------------------------------------------------------------------------
-- Every status, just before and just after the 48 hours
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_case record;
  v_tip public.ticket_tips;
  v_fixture public.fixtures;
  v_result text;
BEGIN
  FOR v_case IN
    SELECT s.status, d.is_late,
           CASE
             WHEN s.status IN ('CANC', 'AWD', 'WO') THEN 'void'
             WHEN d.is_late THEN 'void'
             WHEN s.status IN ('FT', 'AET', 'PEN') THEN 'won'
           END AS expected
      FROM unnest(ARRAY['TBD', 'NS', '1H', 'HT', '2H', 'ET', 'BT', 'P', 'SUSP', 'INT', 'FT',
                        'AET', 'PEN', 'PST', 'CANC', 'ABD', 'AWD', 'WO', 'LIVE']) AS s(status)
     CROSS JOIN (VALUES (false), (true)) AS d(is_late)
  LOOP
    -- The late match was replayed after the deadline.
    v_tip.outcome := 'home';
    v_tip.original_kickoff_at := now() - CASE WHEN v_case.is_late THEN interval '49 hours'
                                              ELSE interval '47 hours' END;
    v_fixture.status := v_case.status;
    v_fixture.kickoff_at := now() - interval '30 minutes';
    v_fixture.synced_at := now();
    v_fixture.home_goals := CASE WHEN v_case.status IN ('FT', 'AET', 'PEN') THEN 1 END;
    v_fixture.away_goals := CASE WHEN v_case.status IN ('FT', 'AET', 'PEN') THEN 0 END;

    v_result := public.tip_result(v_tip, v_fixture, 48);
    IF v_result IS DISTINCT FROM v_case.expected THEN
      RAISE EXCEPTION 'status % (late: %): %', v_case.status, v_case.is_late, v_result;
    END IF;
  END LOOP;

  -- Played in time, downloaded late: the result counts.
  v_fixture.status := 'FT';
  v_fixture.home_goals := 0;
  v_fixture.away_goals := 1;
  v_fixture.kickoff_at := v_tip.original_kickoff_at;
  IF public.tip_result(v_tip, v_fixture, 48) IS DISTINCT FROM 'lost' THEN
    RAISE EXCEPTION 'deadline: a result downloaded late did not count';
  END IF;
  -- The source has not answered since the deadline: nothing is void.
  v_fixture.status := 'PST';
  v_fixture.synced_at := v_tip.original_kickoff_at + interval '47 hours';
  IF public.tip_result(v_tip, v_fixture, 48) IS NOT NULL THEN
    RAISE EXCEPTION 'deadline: an outage of the source voided a tip';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- What is downloaded, and what raises an alert
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_ids bigint[];
  v_new integer;
BEGIN
  UPDATE public.ticket_tips SET status = 'void' WHERE status = 'open';
  DELETE FROM public.settlement_alerts;
  PERFORM public.post_coin_transaction(
    'd1000000-0000-0000-0000-00000000000a', 'adjustment', 1000, 'settlement_checks 2', 'settlement_checks');
  PERFORM pg_temp.submit('open', '{"8": "home", "9": "home", "10": "home", "11": "home", "12": "home"}');
  PERFORM pg_temp.play(8, '2H', NULL, NULL, interval '99 minutes');
  PERFORM pg_temp.play(9, 'NS', NULL, NULL, interval '9 hours');
  PERFORM pg_temp.play(10, 'PST', NULL, NULL, interval '9 hours');
  PERFORM pg_temp.play(11, 'PST', NULL, NULL, interval '50 hours');
  -- Moved to next week: still followed from the original kickoff.
  PERFORM pg_temp.play(12, 'NS', NULL, NULL, interval '9 hours');
  UPDATE public.fixtures SET kickoff_at = now() + interval '7 days' WHERE id = -12;
  -- A disabled league does not leave its tickets open.
  UPDATE public.leagues SET is_enabled = false WHERE id = -1;

  -- Freshly downloaded matches are left alone.
  IF EXISTS (SELECT 1 FROM public.fixtures_due_for_result() AS id WHERE id < 0) THEN
    RAISE EXCEPTION 'awaiting: a fresh match is asked for again';
  END IF;
  UPDATE public.fixtures SET synced_at = now() - interval '4 hours' WHERE id < 0;
  SELECT array_agg(id ORDER BY id DESC) INTO v_ids FROM public.fixtures_awaiting_result() AS id WHERE id < 0;
  IF v_ids IS DISTINCT FROM ARRAY[-9, -10, -11, -12]::bigint[] THEN
    RAISE EXCEPTION 'awaiting: %', v_ids;
  END IF;
  -- Asking counts even if no answer arrives.
  IF EXISTS (SELECT 1 FROM public.fixtures_awaiting_result() AS id WHERE id < 0) THEN
    RAISE EXCEPTION 'awaiting: an unanswered question is repeated at once';
  END IF;

  -- 20 minutes after the expected end every 10 minutes, hours later more rarely.
  UPDATE public.fixtures SET result_requested_at = NULL, synced_at = now() - interval '11 minutes'
   WHERE id < 0;
  UPDATE public.ticket_tips SET original_kickoff_at = now() - interval '130 minutes'
   WHERE fixture_id = -8 AND status = 'open';
  SELECT array_agg(id) INTO v_ids FROM public.fixtures_due_for_result() AS id WHERE id < 0;
  IF v_ids IS DISTINCT FROM ARRAY[-8]::bigint[] THEN
    RAISE EXCEPTION 'awaiting: wrong matches after 11 minutes: %', v_ids;
  END IF;
  -- Once the wait runs out, the last question comes at once.
  UPDATE public.ticket_tips SET original_kickoff_at = now() - interval '48 hours 5 minutes'
   WHERE fixture_id = -10 AND status = 'open';
  SELECT array_agg(id ORDER BY id DESC) INTO v_ids FROM public.fixtures_due_for_result() AS id WHERE id < 0;
  IF v_ids IS DISTINCT FROM ARRAY[-8, -10]::bigint[] THEN
    RAISE EXCEPTION 'awaiting: wrong matches at the deadline: %', v_ids;
  END IF;
  UPDATE public.ticket_tips SET original_kickoff_at = now() - interval '9 hours'
   WHERE fixture_id = -10 AND status = 'open';

  v_new := public.update_settlement_alerts();
  SELECT array_agg(fixture_id ORDER BY fixture_id DESC) INTO v_ids
    FROM public.settlement_alerts WHERE fixture_id < 0;
  IF v_new < 2 OR v_ids IS DISTINCT FROM ARRAY[-9, -11]::bigint[] THEN
    RAISE EXCEPTION 'alerts: % new, matches %', v_new, v_ids;
  END IF;
  IF public.update_settlement_alerts() <> 0 THEN
    RAISE EXCEPTION 'alerts: the same match was reported twice';
  END IF;

  PERFORM pg_temp.play(9, 'FT', 1, 0, interval '9 hours');
  PERFORM public.settle_tickets();
  PERFORM public.update_settlement_alerts();
  IF EXISTS (SELECT 1 FROM public.settlement_alerts WHERE fixture_id < 0) THEN
    RAISE EXCEPTION 'alerts: a solved match is still listed';
  END IF;
END;
$$;

SET CONSTRAINTS ALL IMMEDIATE;

ROLLBACK;

\echo 'ticket settlement checks: PASS'
