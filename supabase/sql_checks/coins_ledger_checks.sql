\echo 'coins ledger checks starting...'

BEGIN;

SET LOCAL search_path TO pg_catalog, public, auth;

INSERT INTO auth.users (id, email_confirmed_at, raw_user_meta_data)
VALUES
  ('c0000000-0000-0000-0000-00000000000a', now(), '{"nickname":"ledger_test_a","avatar_key":"default","consents":["adult","terms","privacy"]}'::jsonb),
  ('c0000000-0000-0000-0000-00000000000b', now(), '{"nickname":"ledger_test_b","avatar_key":"default","consents":["adult","terms","privacy"]}'::jsonb);

-- ---------------------------------------------------------------------------
-- Clients (and the service key) can only read
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_role text;
  v_function text;
BEGIN
  IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid = 'public.coins_ledger'::regclass) THEN
    RAISE EXCEPTION 'ledger: RLS is off';
  END IF;

  IF has_table_privilege('anon', 'public.coins_ledger', 'SELECT') THEN
    RAISE EXCEPTION 'ledger: anon can read';
  END IF;

  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_table_privilege(v_role, 'public.coins_ledger', 'INSERT, UPDATE, DELETE, TRUNCATE')
       OR has_any_column_privilege(v_role, 'public.coins_ledger', 'INSERT, UPDATE') THEN
      RAISE EXCEPTION 'ledger: % can write coins_ledger', v_role;
    END IF;
    IF has_table_privilege(v_role, 'public.user_stats', 'INSERT, UPDATE, DELETE, TRUNCATE')
       OR has_any_column_privilege(v_role, 'public.user_stats', 'INSERT, UPDATE') THEN
      RAISE EXCEPTION 'ledger: % can write user_stats', v_role;
    END IF;
    FOREACH v_function IN ARRAY ARRAY[
      'public.post_coin_transaction(uuid, text, integer, text, text)',
      'public.admin_adjust_tippcoins(uuid, integer, text, text)'
    ] LOOP
      IF has_function_privilege(v_role, v_function, 'EXECUTE') THEN
        RAISE EXCEPTION 'ledger: % can call %', v_role, v_function;
      END IF;
    END LOOP;
  END LOOP;
END;
$$;

-- ---------------------------------------------------------------------------
-- Movements
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_a uuid := 'c0000000-0000-0000-0000-00000000000a';
  v_b uuid := 'c0000000-0000-0000-0000-00000000000b';
  v_result jsonb;
  v_repeat jsonb;
  v_count integer;
  v_case record;
BEGIN
  -- Bonuses arrive through the ledger, once.
  PERFORM set_config('request.jwt.claim.sub', v_a::text, true);
  SET LOCAL ROLE authenticated;
  v_result := public.grant_signup_bonus_if_eligible();
  IF NOT (v_result ->> 'granted')::boolean OR (v_result ->> 'amount')::int <> 500 THEN
    RAISE EXCEPTION 'ledger: signup bonus failed: %', v_result;
  END IF;
  PERFORM public.grant_signup_bonus_if_eligible();
  v_result := public.grant_daily_bonus_if_eligible();
  IF NOT (v_result ->> 'granted')::boolean THEN
    RAISE EXCEPTION 'ledger: daily bonus failed: %', v_result;
  END IF;
  -- Repeating never turns into rate_limited once today's bonus is claimed.
  FOR i IN 1..10 LOOP
    v_result := public.grant_daily_bonus_if_eligible();
    IF v_result ->> 'reason' <> 'already_claimed_today' THEN
      RAISE EXCEPTION 'ledger: repeated claim answered %', v_result;
    END IF;
  END LOOP;

  IF (SELECT array_agg((type, amount, balance_after)::text ORDER BY id) FROM public.coins_ledger)
     IS DISTINCT FROM ARRAY['(signup_bonus,500,500)', '(daily_bonus,50,550)'] THEN
    RAISE EXCEPTION 'ledger: unexpected bonus rows';
  END IF;

  -- Another user sees none of it.
  PERFORM set_config('request.jwt.claim.sub', v_b::text, true);
  SELECT count(*) INTO v_count FROM public.coins_ledger;
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'ledger: another user can read the movements';
  END IF;
  RESET ROLE;

  -- Stake: posted once per reference.
  v_result := public.post_coin_transaction(v_a, 'stake', -100, 'ticket-1');
  v_repeat := public.post_coin_transaction(v_a, 'stake', -100, 'ticket-1');
  IF v_result <> jsonb_build_object('posted', true, 'entry_id', v_result -> 'entry_id', 'balance', 450)
     OR v_repeat <> v_result || '{"posted": false}' THEN
    RAISE EXCEPTION 'ledger: repeated stake is not idempotent: % / %', v_result, v_repeat;
  END IF;

  BEGIN
    PERFORM public.post_coin_transaction(v_a, 'stake', -200, 'ticket-1');
    RAISE EXCEPTION 'ledger: a reference can be reused with another amount';
  EXCEPTION WHEN SQLSTATE 'TC002' THEN NULL;
  END;

  -- The same reference may have a stake and a payout.
  PERFORM public.post_coin_transaction(v_a, 'payout', 185, 'ticket-1');

  BEGIN
    PERFORM public.post_coin_transaction(v_a, 'stake', -636, 'ticket-2');
    RAISE EXCEPTION 'ledger: the balance can go below zero';
  EXCEPTION WHEN SQLSTATE 'TC001' THEN NULL;
  END;

  -- Wrong type or sign, missing reason, missing reference.
  FOR v_case IN
    SELECT * FROM (VALUES
      ('gift', 1, 'x', NULL),
      ('stake', 1, 'x', NULL),
      ('payout', -1, 'x', NULL),
      ('refund', 0, 'x', NULL),
      ('daily_bonus', -1, 'x', NULL),
      ('adjustment', 5, 'x', NULL),
      ('adjustment', 5, 'x', '  '),
      ('refund', 5, ' ', NULL)
    ) AS t(type, amount, reference_id, note)
  LOOP
    BEGIN
      PERFORM public.post_coin_transaction(v_a, v_case.type, v_case.amount, v_case.reference_id, v_case.note);
      RAISE EXCEPTION 'ledger: invalid movement accepted: %', v_case;
    EXCEPTION WHEN check_violation THEN NULL;
    END;
  END LOOP;

  -- Manual correction notifies the user exactly once.
  PERFORM public.admin_adjust_tippcoins(v_a, -35, 'test correction', 'fix-1');
  PERFORM public.admin_adjust_tippcoins(v_a, -35, 'test correction', 'fix-1');
  SELECT count(*) INTO v_count FROM public.user_events
   WHERE user_id = v_a AND type = 'tippcoin_debit' AND code = 'adjustment' AND amount = 35;
  IF v_count <> 1 THEN
    RAISE EXCEPTION 'ledger: correction created % events', v_count;
  END IF;

  IF (SELECT tippcoins FROM public.user_stats WHERE user_id = v_a) <> 600
     OR (SELECT sum(amount) FROM public.coins_ledger WHERE user_id = v_a) <> 600 THEN
    RAISE EXCEPTION 'ledger: sum and balance differ';
  END IF;

  SET CONSTRAINTS ALL IMMEDIATE;
END;
$$;

-- ---------------------------------------------------------------------------
-- Even the database owner cannot break the match by accident
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_a uuid := 'c0000000-0000-0000-0000-00000000000a';
  v_b uuid := 'c0000000-0000-0000-0000-00000000000b';
  v_sql text;
BEGIN
  FOREACH v_sql IN ARRAY ARRAY[
    format('UPDATE public.user_stats SET tippcoins = 9999 WHERE user_id = %L', v_a),
    format('INSERT INTO public.user_stats (user_id, tippcoins) VALUES (%L, 10)', v_b),
    format('INSERT INTO public.coins_ledger (user_id, type, amount, balance_after, reference_id) VALUES (%L, ''payout'', 5, 5, ''x'')', v_b)
  ] LOOP
    BEGIN
      EXECUTE v_sql;
      RAISE EXCEPTION 'ledger: balance and ledger can diverge: %', v_sql;
    EXCEPTION WHEN integrity_constraint_violation THEN NULL;
    END;
  END LOOP;

  FOREACH v_sql IN ARRAY ARRAY[
    'UPDATE public.coins_ledger SET note = ''x''',
    'DELETE FROM public.coins_ledger'
  ] LOOP
    BEGIN
      EXECUTE v_sql;
      RAISE EXCEPTION 'ledger: rows can be rewritten: %', v_sql;
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
  END LOOP;

  -- Deleting the account removes its movements.
  DELETE FROM auth.users WHERE id = v_a;
  IF EXISTS (SELECT 1 FROM public.coins_ledger WHERE user_id = v_a) THEN
    RAISE EXCEPTION 'ledger: movements survive the account deletion';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Whole database: every balance equals the sum of its movements
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_mismatches integer;
BEGIN
  SELECT count(*) INTO v_mismatches
    FROM public.user_stats s
    FULL JOIN (
      SELECT user_id, sum(amount) AS total FROM public.coins_ledger GROUP BY user_id
    ) l USING (user_id)
   WHERE coalesce(s.tippcoins, 0) <> coalesce(l.total, 0);
  IF v_mismatches <> 0 THEN
    RAISE EXCEPTION 'ledger: % users have a balance that differs from the ledger', v_mismatches;
  END IF;
END;
$$;

ROLLBACK;

\echo 'coins ledger checks: PASS'
