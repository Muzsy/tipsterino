\echo 'tickets checks starting...'

-- A ticket cannot be submitted with forged odds, a forged result or in someone
-- else's name; every refusal leaves the balance alone. Rolled back at the end.

BEGIN;

SET LOCAL search_path TO pg_catalog, public;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_table text;
  v_role text;
  v_function text;
BEGIN
  FOREACH v_table IN ARRAY ARRAY['public.tickets', 'public.ticket_tips'] LOOP
    IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid = v_table::regclass) THEN
      RAISE EXCEPTION 'privileges: RLS is off on %', v_table;
    END IF;
    FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
      IF has_table_privilege(v_role, v_table, 'INSERT, UPDATE, DELETE, TRUNCATE')
         OR has_any_column_privilege(v_role, v_table, 'INSERT, UPDATE') THEN
        RAISE EXCEPTION 'privileges: % can write %', v_role, v_table;
      END IF;
    END LOOP;
    FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
      IF has_any_column_privilege(v_role, v_table, 'SELECT') THEN
        RAISE EXCEPTION 'privileges: % can read %', v_role, v_table;
      END IF;
    END LOOP;
  END LOOP;

  FOREACH v_function IN ARRAY ARRAY[
    'public.submit_ticket(uuid, integer, jsonb)',
    'public.list_tickets(boolean, integer, timestamptz, uuid)',
    'public.get_ticket(uuid)'
  ] LOOP
    IF has_function_privilege('anon', v_function, 'EXECUTE') THEN
      RAISE EXCEPTION 'privileges: a guest can call %', v_function;
    END IF;
    IF NOT has_function_privilege('authenticated', v_function, 'EXECUTE') THEN
      RAISE EXCEPTION 'privileges: a user cannot call %', v_function;
    END IF;
  END LOOP;
  IF has_function_privilege('authenticated', 'public.ticket_to_json(public.tickets)', 'EXECUTE') THEN
    RAISE EXCEPTION 'privileges: a user can call ticket_to_json';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Test data: two users with 500 TippCoins, and one match for every case
-- ---------------------------------------------------------------------------
INSERT INTO auth.users (id, email_confirmed_at, raw_user_meta_data) VALUES
  ('d0000000-0000-0000-0000-00000000000a', now(), '{"nickname":"ticket_test_a","avatar_key":"default","consents":["adult","terms","privacy"]}'),
  ('d0000000-0000-0000-0000-00000000000b', now(), '{"nickname":"ticket_test_b","avatar_key":"default","consents":["adult","terms","privacy"]}');

SELECT public.post_coin_transaction(id, 'adjustment', 500, 'tickets_checks', 'tickets_checks')
  FROM auth.users WHERE id::text LIKE 'd0000000-0000-0000-0000-00000000000_';

INSERT INTO public.leagues (id, name, is_enabled) VALUES
  (-1, 'Enabled test league', true),
  (-2, 'Disabled test league', false);

INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team) VALUES
  (-1, -1, 2026, now() + interval '3 days', 'NS', 'One', 'B'),
  (-2, -1, 2026, now() + interval '1 day', 'NS', 'Two', 'B'),
  (-3, -1, 2026, now() + interval '2 days', 'NS', 'Three', 'B'),
  (-4, -1, 2026, now() + interval '1 minute', 'NS', 'Closed', 'B'),
  (-5, -1, 2026, now() - interval '1 hour', '1H', 'Started', 'B'),
  (-6, -1, 2026, now() + interval '1 day', 'PST', 'Postponed', 'B'),
  (-7, -1, 2026, now() + interval '1 day', 'NS', 'Stale odds', 'B'),
  (-8, -1, 2026, now() + interval '1 day', 'NS', 'No odds', 'B'),
  (-9, -2, 2026, now() + interval '1 day', 'NS', 'Disabled league', 'B');
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
SELECT -100 - i, -1, 2026, now() + interval '4 days', 'NS', 'Many ' || i, 'B'
  FROM generate_series(1, 13) AS i;

-- The source changed the odds long ago; match -7 is missing from the last downloads.
INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at, synced_at)
SELECT id, 7,
       CASE id WHEN -1 THEN 1.85 WHEN -2 THEN 2.10 ELSE 3.00 END, 3.40, 4.20,
       now() - interval '6 days',
       now() - CASE id WHEN -7 THEN interval '7 hours' ELSE interval '1 hour' END
  FROM public.fixtures WHERE id < 0 AND id <> -8;

-- ---------------------------------------------------------------------------
-- Submitting
-- ---------------------------------------------------------------------------
CREATE FUNCTION pg_temp.tip(p_id bigint, p_outcome text, p_odds numeric)
  RETURNS jsonb LANGUAGE sql
  AS $$ SELECT jsonb_build_object('fixture_id', p_id, 'outcome', p_outcome, 'odds', p_odds) $$;

CREATE FUNCTION pg_temp.submit(p_stake integer, VARIADIC p_tips jsonb[])
  RETURNS jsonb LANGUAGE sql
  AS $$ SELECT public.submit_ticket(gen_random_uuid(), p_stake, to_jsonb(p_tips)) $$;

DO $$
DECLARE
  v_a uuid := 'd0000000-0000-0000-0000-00000000000a';
  v_b uuid := 'd0000000-0000-0000-0000-00000000000b';
  v_request uuid := gen_random_uuid();
  v_tips jsonb := jsonb_build_array(
    pg_temp.tip(-1, 'home', 1.85), pg_temp.tip(-2, 'home', 2.10), pg_temp.tip(-3, 'draw', 3.40));
  v_answer jsonb;
  v_repeat jsonb;
  v_ticket public.tickets;
  v_many jsonb[];
  v_case record;
  v_count integer;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', v_a::text, true);
  SET LOCAL ROLE authenticated;

  -- The worked example of the specification: 100 x 1.85 x 2.10 x 3.40 = 1320.
  v_answer := public.submit_ticket(v_request, 100, v_tips);
  v_repeat := public.submit_ticket(v_request, 100, v_tips);
  RESET ROLE;

  IF v_answer ->> 'status' <> 'accepted' OR v_answer IS DISTINCT FROM v_repeat THEN
    RAISE EXCEPTION 'submit: % then %', v_answer, v_repeat;
  END IF;
  SELECT * INTO STRICT v_ticket FROM public.tickets WHERE user_id = v_a;
  IF (v_ticket.stake, v_ticket.total_odds, v_ticket.potential_payout, v_ticket.payout_max,
      v_ticket.postponed_wait_hours, v_ticket.status)
     IS DISTINCT FROM (100, 13.209, 1320, 100000, 48, 'open') THEN
    RAISE EXCEPTION 'submit: wrong ticket %', v_ticket;
  END IF;
  IF (SELECT count(*) FROM public.ticket_tips t JOIN public.fixtures f ON f.id = t.fixture_id
       WHERE t.ticket_id = v_ticket.id AND t.original_kickoff_at = f.kickoff_at) <> 3 THEN
    RAISE EXCEPTION 'submit: wrong tips';
  END IF;
  IF (SELECT array_agg(amount) FROM public.coins_ledger
       WHERE user_id = v_a AND type = 'stake' AND reference_id = v_ticket.id::text)
     IS DISTINCT FROM ARRAY[-100] THEN
    RAISE EXCEPTION 'submit: the stake is not in the ledger exactly once';
  END IF;

  -- Later changes of odds and settings do not touch the ticket.
  UPDATE public.odds SET home = 9.99 WHERE fixture_id = -1;
  UPDATE public.app_settings SET value = 1000 WHERE key = 'payout_max';
  SET LOCAL ROLE authenticated;
  IF public.get_ticket(v_ticket.id) IS DISTINCT FROM v_answer -> 'ticket' THEN
    RAISE EXCEPTION 'submit: the ticket changed to %', public.get_ticket(v_ticket.id);
  END IF;
  -- The same request still finds its ticket, other content under its id fails.
  IF public.submit_ticket(v_request, 100, v_tips) IS DISTINCT FROM v_answer THEN
    RAISE EXCEPTION 'submit: a late repeat did not return the ticket';
  END IF;
  FOR v_case IN
    SELECT 101 AS stake, v_tips AS tips
    UNION ALL SELECT 100, v_tips - 2
    UNION ALL SELECT 100, jsonb_set(v_tips, '{0,outcome}', '"away"')
  LOOP
    BEGIN
      PERFORM public.submit_ticket(v_request, v_case.stake, v_case.tips);
      RAISE EXCEPTION 'submit: a reused request id was accepted';
    EXCEPTION WHEN SQLSTATE 'TC003' THEN NULL;
    END;
  END LOOP;

  -- The payout is capped by the setting: 100 x 3.00^3 = 2700.
  v_answer := pg_temp.submit(100, pg_temp.tip(-101, 'home', 3), pg_temp.tip(-102, 'home', 3),
                             pg_temp.tip(-103, 'home', 3));
  IF (v_answer #>> '{ticket,potential_payout}')::int IS DISTINCT FROM 1000 THEN
    RAISE EXCEPTION 'submit: the payout is not capped: %', v_answer;
  END IF;
  RESET ROLE;
  UPDATE public.app_settings SET value = 100000 WHERE key = 'payout_max';

  -- Refusals. User A has 300 left.
  SELECT array_agg(pg_temp.tip(-100 - i, 'home', 3)) INTO v_many FROM generate_series(1, 13) AS i;
  SELECT count(*) INTO v_count FROM public.coins_ledger;
  SET LOCAL ROLE authenticated;
  FOR v_case IN
    SELECT * FROM (VALUES
      ('no tips', 10, ARRAY[]::jsonb[],
        '{"reason":"no_tips"}'::jsonb),
      ('13 tips', 10, v_many,
        '{"reason":"too_many_tips","limit":12}'),
      ('two tips on a match', 10, ARRAY[pg_temp.tip(-2, 'home', 2.10), pg_temp.tip(-2, 'draw', 3.40)],
        '{"reason":"duplicate_fixture"}'),
      ('low stake', 9, ARRAY[pg_temp.tip(-2, 'home', 2.10)],
        '{"reason":"stake_out_of_range","min":10,"max":500}'),
      ('negative stake', -100, ARRAY[pg_temp.tip(-2, 'home', 2.10)],
        '{"reason":"stake_out_of_range","min":10,"max":500}'),
      ('high stake', 501, ARRAY[pg_temp.tip(-2, 'home', 2.10)],
        '{"reason":"stake_out_of_range","min":10,"max":500}'),
      ('low balance', 301, ARRAY[pg_temp.tip(-2, 'home', 2.10)],
        '{"reason":"insufficient_balance","balance":300}'),
      ('forged odds', 10, ARRAY[pg_temp.tip(-2, 'home', 500)],
        '{"reason":"tips_unavailable","tips":[{"fixture_id":-2,"problem":"odds_changed","odds":2.10}]}'),
      ('changed odds', 10, ARRAY[pg_temp.tip(-1, 'home', 1.85)],
        '{"reason":"tips_unavailable","tips":[{"fixture_id":-1,"problem":"odds_changed","odds":9.99}]}'),
      ('unavailable matches', 10,
        ARRAY[pg_temp.tip(-2, 'home', 2.10), pg_temp.tip(-4, 'home', 3), pg_temp.tip(-5, 'home', 3),
              pg_temp.tip(-6, 'home', 3), pg_temp.tip(-7, 'home', 3), pg_temp.tip(-8, 'home', 3),
              pg_temp.tip(-9, 'home', 3), pg_temp.tip(-999, 'home', 3)],
        '{"reason":"tips_unavailable","tips":[
          {"fixture_id":-4,"problem":"closed","odds":null},
          {"fixture_id":-5,"problem":"closed","odds":null},
          {"fixture_id":-6,"problem":"closed","odds":null},
          {"fixture_id":-7,"problem":"odds_stale","odds":null},
          {"fixture_id":-8,"problem":"odds_stale","odds":null},
          {"fixture_id":-9,"problem":"closed","odds":null},
          {"fixture_id":-999,"problem":"closed","odds":null}]}')
    ) AS c(name, stake, tips, expected)
  LOOP
    v_answer := pg_temp.submit(v_case.stake, VARIADIC v_case.tips);
    -- The order of the reported tips is not part of the contract.
    IF NOT (v_answer @> v_case.expected AND v_case.expected || '{"status":"rejected"}' @> v_answer) THEN
      RAISE EXCEPTION 'refusal, %: %', v_case.name, v_answer;
    END IF;
  END LOOP;

  -- Forged results, foreign users and wrong types.
  FOR v_case IN
    SELECT tips FROM (VALUES
      ('[{"fixture_id":-2,"outcome":"home","odds":2.10,"status":"won"}]'::jsonb),
      ('[{"fixture_id":-2,"outcome":"home","odds":2.10,"user_id":"d0000000-0000-0000-0000-00000000000b"}]'),
      ('[{"fixture_id":-2,"outcome":"home"}]'),
      ('[{"fixture_id":-2,"odds":2.10}]'),
      ('[{"fixture_id":"-2","outcome":"home","odds":2.10}]'),
      ('[{"fixture_id":-2.5,"outcome":"home","odds":2.10}]'),
      ('[{"fixture_id":-2,"outcome":"over","odds":2.10}]'),
      ('[{"fixture_id":-2,"outcome":"home","odds":null}]'),
      ('[1]'),
      ('{}'),
      (NULL)
    ) AS c(tips)
  LOOP
    BEGIN
      v_answer := public.submit_ticket(gen_random_uuid(), 10, v_case.tips);
      RAISE EXCEPTION 'invalid request % answered %', v_case.tips, v_answer;
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
  END LOOP;
  RESET ROLE;

  IF (SELECT count(*) FROM public.coins_ledger) <> v_count
     OR (SELECT count(*) FROM public.tickets WHERE user_id IN (v_a, v_b)) <> 2 THEN
    RAISE EXCEPTION 'refusal: something was written';
  END IF;

  -- The limits come from the settings, and 12 tips fit an integer payout.
  UPDATE public.app_settings SET value = 20 WHERE key = 'stake_min';
  SET LOCAL ROLE authenticated;
  IF pg_temp.submit(10, pg_temp.tip(-2, 'home', 2.10)) ->> 'reason' <> 'stake_out_of_range' THEN
    RAISE EXCEPTION 'settings: stake_min is not used';
  END IF;
  v_answer := pg_temp.submit(300, VARIADIC v_many[1:12]);
  IF (v_answer #>> '{ticket,potential_payout}')::int IS DISTINCT FROM 100000 THEN
    RAISE EXCEPTION 'submit: 12 tips: %', v_answer;
  END IF;

  -- Low odds need the stake that wins at least 1 TippCoin after rounding down.
  RESET ROLE;
  UPDATE public.app_settings SET value = 10 WHERE key = 'stake_min';
  UPDATE public.odds SET home = 1.08 WHERE fixture_id = -110;
  UPDATE public.odds SET home = 1.01 WHERE fixture_id = -111;
  PERFORM public.post_coin_transaction(v_a, 'adjustment', 500, 'tickets_checks_low', 'tickets_checks');
  SET LOCAL ROLE authenticated;
  FOR v_case IN
    SELECT * FROM (VALUES
      (10, ARRAY[pg_temp.tip(-110, 'home', 1.08)], 13, NULL::integer),
      (12, ARRAY[pg_temp.tip(-110, 'home', 1.08)], 13, NULL),
      (13, ARRAY[pg_temp.tip(-110, 'home', 1.08)], NULL, 14),
      (99, ARRAY[pg_temp.tip(-111, 'home', 1.01)], 100, NULL),
      (100, ARRAY[pg_temp.tip(-111, 'home', 1.01)], NULL, 101),
      (11, ARRAY[pg_temp.tip(-110, 'home', 1.08), pg_temp.tip(-111, 'home', 1.01)], 12, NULL),
      (12, ARRAY[pg_temp.tip(-110, 'home', 1.08), pg_temp.tip(-111, 'home', 1.01)], NULL, 13)
    ) AS c(stake, tips, min, payout)
  LOOP
    v_answer := pg_temp.submit(v_case.stake, VARIADIC v_case.tips);
    IF (v_answer ->> 'min')::integer IS DISTINCT FROM v_case.min
       OR (v_answer #>> '{ticket,potential_payout}')::integer IS DISTINCT FROM v_case.payout
       OR v_answer ->> 'status' <> (CASE WHEN v_case.min IS NULL THEN 'accepted' ELSE 'rejected' END) THEN
      RAISE EXCEPTION 'low odds, stake %: %', v_case.stake, v_answer;
    END IF;
  END LOOP;

  -- Another user reaches neither the ticket nor the request.
  PERFORM set_config('request.jwt.claim.sub', v_b::text, true);
  IF public.get_ticket(v_ticket.id) IS NOT NULL
     OR EXISTS (SELECT 1 FROM public.list_tickets(false)) THEN
    RAISE EXCEPTION 'reading: user B sees a ticket of user A';
  END IF;
  RESET ROLE;
END;
$$;

-- ---------------------------------------------------------------------------
-- Lists
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_b uuid := 'd0000000-0000-0000-0000-00000000000b';
  v_ids uuid[];
  v_page jsonb[];
  v_page_2 jsonb[];
BEGIN
  PERFORM set_config('request.jwt.claim.sub', v_b::text, true);

  -- Submitted in the order: 3 days, 1 day, 2 days to the first kickoff.
  UPDATE public.app_settings SET value = 10 WHERE key = 'stake_min';
  v_ids := ARRAY[
    pg_temp.submit(10, pg_temp.tip(-1, 'draw', 3.40), pg_temp.tip(-101, 'home', 3)) #>> '{ticket,id}',
    pg_temp.submit(10, pg_temp.tip(-2, 'home', 2.10), pg_temp.tip(-101, 'home', 3)) #>> '{ticket,id}',
    pg_temp.submit(10, pg_temp.tip(-3, 'draw', 3.40), pg_temp.tip(-1, 'draw', 3.40)) #>> '{ticket,id}'
  ]::uuid[];

  SET LOCAL ROLE authenticated;
  SELECT array_agg(t) INTO v_page FROM public.list_tickets(false, 2) AS t;
  SELECT array_agg(t) INTO v_page_2 FROM public.list_tickets(
    false, 2, (v_page[2] ->> 'next_kickoff_at')::timestamptz, (v_page[2] ->> 'id')::uuid) AS t;
  RESET ROLE;
  IF ARRAY[v_page[1] ->> 'id', v_page[2] ->> 'id', v_page_2[1] ->> 'id']::uuid[]
       IS DISTINCT FROM ARRAY[v_ids[2], v_ids[3], v_ids[1]]
     OR cardinality(v_page) <> 2 OR cardinality(v_page_2) <> 1 THEN
    RAISE EXCEPTION 'list: wrong order of open tickets: % / %', v_page, v_page_2;
  END IF;

  -- A decided tip no longer counts for the next kickoff.
  UPDATE public.ticket_tips SET status = 'won' WHERE ticket_id = v_ids[2] AND fixture_id = -2;
  IF (public.get_ticket(v_ids[2]) ->> 'next_kickoff_at')::timestamptz <> now() + interval '4 days' THEN
    RAISE EXCEPTION 'list: the next kickoff counts a decided tip';
  END IF;

  UPDATE public.tickets SET status = 'lost', payout = 0, settled_at = now() - interval '2 hours'
   WHERE id = v_ids[1];
  UPDATE public.tickets SET status = 'won', payout = 63, settled_at = now() - interval '1 hour'
   WHERE id = v_ids[2];
  SET LOCAL ROLE authenticated;
  SELECT array_agg(t) INTO v_page FROM public.list_tickets(true, 1) AS t;
  SELECT array_agg(t) INTO v_page_2 FROM public.list_tickets(
    true, 1, (v_page[1] ->> 'settled_at')::timestamptz, (v_page[1] ->> 'id')::uuid) AS t;
  RESET ROLE;
  IF ARRAY[v_page[1] ->> 'id', v_page_2[1] ->> 'id']::uuid[]
       IS DISTINCT FROM ARRAY[v_ids[2], v_ids[1]] THEN
    RAISE EXCEPTION 'list: wrong order of settled tickets';
  END IF;

  BEGIN
    UPDATE public.tickets SET status = 'won' WHERE id = v_ids[3];
    RAISE EXCEPTION 'tickets: won without a payout';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
END;
$$;

SET CONSTRAINTS ALL IMMEDIATE;

ROLLBACK;

\echo 'tickets checks: PASS'
