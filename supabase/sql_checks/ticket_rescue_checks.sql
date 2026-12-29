\echo 'ticket rescue checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('da000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'rescue_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('da000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
CREATE FUNCTION pg_temp.act(p_key text, p_call text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT to_jsonb(' || p_call || ')' INTO v_answer;
  RESET ROLE;
  PERFORM set_config('request.jwt.claim.sub', '', true);
  RETURN v_answer;
END $$;
CREATE FUNCTION pg_temp.state(p_ticket uuid, p_key text DEFAULT 'a') RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, format('public.get_ticket_rescue(%L)', p_ticket));
$$;
CREATE FUNCTION pg_temp.rescue(p_ticket uuid, p_price integer DEFAULT 30) RETURNS text LANGUAGE sql AS $$
  SELECT coalesce(a ->> 'reason', a ->> 'payout')
    FROM pg_temp.act('a', format('public.rescue_ticket(%L, %s)', p_ticket, p_price)) a;
$$;

INSERT INTO public.leagues (id, name) VALUES (-1, 'Rescue test league');
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
SELECT -i, -1, 2030, now() - interval '1 day', 'FT', 'Home', 'Away' FROM generate_series(1, 5) i;

-- A ticket of the user a, with odds of 2.00 for every tip.
CREATE FUNCTION pg_temp.ticket(p_status text, p_tips text[], p_stake integer DEFAULT 50) RETURNS uuid LANGUAGE plpgsql AS $$
DECLARE v_id uuid;
BEGIN
  INSERT INTO public.tickets (user_id, request_id, stake, total_odds, potential_payout, payout_max, postponed_wait_hours,
                              status, payout, settled_at)
  VALUES (pg_temp.uid('a'), gen_random_uuid(), p_stake, 8, p_stake * 8, 100000, 48, p_status,
          CASE p_status WHEN 'open' THEN NULL WHEN 'won' THEN 1 ELSE 0 END, CASE WHEN p_status = 'open' THEN NULL ELSE now() END)
  RETURNING id INTO v_id;
  INSERT INTO public.ticket_tips (ticket_id, fixture_id, outcome, odds, original_kickoff_at, status)
  SELECT v_id, -t.i, 'home', 2, now() - interval '1 day', t.status
    FROM unnest(p_tips) WITH ORDINALITY AS t(status, i);
  RETURN v_id;
END $$;

DO $$
DECLARE
  v_role text;
  v_id uuid;
  v_second uuid;
  v_coins integer;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_table_privilege(v_role, 'public.ticket_rescues', 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE')
       OR has_function_privilege(v_role, 'public.ticket_rescue_state(public.tickets)', 'EXECUTE') THEN
      RAISE EXCEPTION '% can access the rescues', v_role;
    END IF;
  END LOOP;
  IF has_function_privilege('anon', 'public.rescue_ticket(uuid, integer)', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon can rescue';
  END IF;

  v_id := pg_temp.ticket('lost', ARRAY['won', 'won', 'lost']);
  PERFORM public.admin_adjust_shop_points(pg_temp.uid('a'), 70, 'test');

  -- Needs both switches.
  PERFORM pg_temp.expect('starts switched off', public.app_setting('ticket_rescue_enabled')::text, '0');
  UPDATE public.app_settings SET value = 1 WHERE key = 'ticket_rescue_enabled';
  PERFORM pg_temp.expect('shop is off', pg_temp.state(v_id)::text, NULL);
  PERFORM pg_temp.expect('off, rescue', pg_temp.rescue(v_id), 'not_available');
  UPDATE public.app_settings SET value = 1 WHERE key = 'shop_enabled';

  -- What cannot be rescued.
  PERFORM pg_temp.expect('two lost', pg_temp.state(pg_temp.ticket('lost', ARRAY['won', 'lost', 'lost']))::text, NULL);
  PERFORM pg_temp.expect('two tips', pg_temp.state(pg_temp.ticket('lost', ARRAY['won', 'lost']))::text, NULL);
  PERFORM pg_temp.expect('won', pg_temp.state(pg_temp.ticket('won', ARRAY['won', 'won', 'won']))::text, NULL);
  PERFORM pg_temp.expect('somebody else''s', pg_temp.state(v_id, 'b')::text, NULL);
  v_second := pg_temp.ticket('lost', ARRAY['won', 'open', 'lost']);
  PERFORM pg_temp.expect('others are open', pg_temp.state(v_second) ->> 'status', 'waiting');
  PERFORM pg_temp.expect('others are open, payout', pg_temp.state(v_second) ->> 'payout', NULL);
  PERFORM pg_temp.expect('others are open, rescue', pg_temp.rescue(v_second), 'not_available');

  -- 50 x 2 x 2, the void tip does not count, and at most 300.
  PERFORM pg_temp.expect('payout', pg_temp.state(v_id) ->> 'payout', '200');
  PERFORM pg_temp.expect('void tip', pg_temp.state(pg_temp.ticket('lost', ARRAY['won', 'void', 'lost'])) ->> 'payout', '100');
  PERFORM pg_temp.expect('only void tips', pg_temp.state(pg_temp.ticket('lost', ARRAY['void', 'void', 'lost'])) ->> 'payout', '50');
  PERFORM pg_temp.expect('limit', pg_temp.state(pg_temp.ticket('lost', ARRAY['won', 'won', 'won', 'lost'])) ->> 'payout', '300');

  -- Too late.
  UPDATE public.app_settings SET value = 1 WHERE key = 'ticket_rescue_days';
  PERFORM pg_temp.expect('too late', pg_temp.state(v_id)::text, NULL);
  UPDATE public.app_settings SET value = 7 WHERE key = 'ticket_rescue_days';

  -- The price that was seen.
  PERFORM pg_temp.expect('another price', pg_temp.rescue(v_id, 20), 'price_changed');
  UPDATE public.app_settings SET value = 71 WHERE key = 'ticket_rescue_price';
  PERFORM pg_temp.expect('not enough', pg_temp.rescue(v_id, 71), 'not_enough');
  UPDATE public.app_settings SET value = 30 WHERE key = 'ticket_rescue_price';

  SELECT tippcoins INTO v_coins FROM public.user_stats WHERE user_id = pg_temp.uid('a');
  PERFORM pg_temp.expect('rescued', pg_temp.rescue(v_id), '200');
  PERFORM pg_temp.expect('repeated', pg_temp.rescue(v_id), '200');
  PERFORM pg_temp.expect('paid once', public.shop_balance(pg_temp.uid('a'))::text, '40');
  PERFORM pg_temp.expect('coins came once',
    (SELECT tippcoins::text FROM public.user_stats WHERE user_id = pg_temp.uid('a')), (coalesce(v_coins, 0) + 200)::text);
  PERFORM pg_temp.expect('state', pg_temp.state(v_id)::text, '{"payout": 200, "status": "used"}');
  -- For everything else the ticket is still a lost one.
  PERFORM pg_temp.expect('ticket', (SELECT status || ' ' || payout FROM public.tickets WHERE id = v_id), 'lost 0');

  -- Once a month.
  v_id := pg_temp.ticket('lost', ARRAY['won', 'won', 'lost']);
  PERFORM pg_temp.expect('second of the month', pg_temp.state(v_id) ->> 'status', 'month_used');
  PERFORM pg_temp.expect('next one', (pg_temp.state(v_id) ->> 'next_at')::timestamptz::text,
    (SELECT ends_at::text FROM public.period_bounds('month', now())));
  PERFORM pg_temp.expect('second, rescue', pg_temp.rescue(v_id), 'not_available');
  UPDATE public.ticket_rescues SET created_at = created_at - interval '32 days';
  PERFORM pg_temp.expect('next month', pg_temp.rescue(v_id), '200');

  DELETE FROM auth.users WHERE id = pg_temp.uid('a');
  PERFORM pg_temp.expect('deleted account', (SELECT count(*)::text FROM public.ticket_rescues), '0');
END;
$$;

-- The balances match the ledger.
SET CONSTRAINTS ALL IMMEDIATE;

ROLLBACK;

\echo 'ticket rescue checks passed'
