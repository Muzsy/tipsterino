\echo 'leaderboard checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

-- Tickets left behind by other tests must not be on the lists.
DELETE FROM public.tickets;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('d2000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'rank_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c', 'd', 'e', 'f']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('d2000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;

CREATE FUNCTION pg_temp.ticket(p_key text, p_status text, p_stake integer, p_payout integer,
                               p_settled_at timestamptz DEFAULT now()) RETURNS void LANGUAGE sql AS $$
  INSERT INTO public.tickets
    (user_id, request_id, stake, total_odds, potential_payout, payout_max,
     postponed_wait_hours, status, payout, settled_at)
  VALUES (pg_temp.uid(p_key), gen_random_uuid(), p_stake, 2, 200, 100000, 48,
          p_status, p_payout, CASE WHEN p_status <> 'open' THEN p_settled_at END);
$$;

CREATE FUNCTION pg_temp.board(p_viewer text, p_period text, p_scope text) RETURNS jsonb
  LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_viewer)::text, true);
  SET LOCAL ROLE authenticated;
  v_answer := public.get_leaderboard(p_period, p_scope);
  RESET ROLE;
  RETURN v_answer;
END $$;

-- The list as text, for example "1a 2b 2c".
CREATE FUNCTION pg_temp.expect(p_viewer text, p_period text, p_scope text, p_list text)
  RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_list text;
BEGIN
  SELECT string_agg((e ->> 'rank') || right(e ->> 'nickname', 1), ' ' ORDER BY n) INTO v_list
    FROM jsonb_array_elements(pg_temp.board(p_viewer, p_period, p_scope) -> 'entries')
         WITH ORDINALITY AS x(e, n);
  IF v_list IS DISTINCT FROM p_list THEN
    RAISE EXCEPTION '% % for %: expected %, got %', p_period, p_scope,
      p_viewer, p_list, v_list;
  END IF;
END $$;

-- ---------------------------------------------------------------------------
-- Privileges and arguments
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_role text;
  v_call text;
  v_state text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_function_privilege(v_role, 'public.rank_users(uuid[], timestamptz, timestamptz)', 'EXECUTE')
       OR has_function_privilege(v_role, 'public.period_bounds(text, timestamptz)', 'EXECUTE') THEN
      RAISE EXCEPTION '% can call the internal functions', v_role;
    END IF;
  END LOOP;

  -- Guests are kept out by the grant and by the function itself.
  IF has_function_privilege('anon', 'public.get_leaderboard(text, text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'a guest can call the leaderboard';
  END IF;
  PERFORM set_config('request.jwt.claim.sub', '', true);
  FOREACH v_call IN ARRAY ARRAY[
    $c$get_leaderboard('week')$c$, $c$get_leaderboard('all', 'friends')$c$
  ] LOOP
    v_state := NULL;
    BEGIN
      EXECUTE 'SELECT public.' || v_call;
    EXCEPTION WHEN OTHERS THEN v_state := SQLSTATE;
    END;
    IF v_state IS DISTINCT FROM '28000' THEN
      RAISE EXCEPTION '% answered a guest: %', v_call, coalesce(v_state, 'without an error');
    END IF;
  END LOOP;

  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid('a')::text, true);
  FOREACH v_call IN ARRAY ARRAY[
    $c$get_leaderboard('day')$c$, $c$get_leaderboard(NULL)$c$,
    $c$get_leaderboard('week', 'team')$c$, $c$get_leaderboard('week', NULL)$c$
  ] LOOP
    v_state := NULL;
    BEGIN
      EXECUTE 'SELECT public.' || v_call;
    EXCEPTION WHEN OTHERS THEN v_state := SQLSTATE;
    END;
    IF v_state IS DISTINCT FROM '22023' THEN
      RAISE EXCEPTION '% answered %', v_call, coalesce(v_state, 'without an error');
    END IF;
  END LOOP;
END;
$$;

-- ---------------------------------------------------------------------------
-- Periods change at midnight in Hungary, also when the clocks change
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_case record;
  v_bounds record;
BEGIN
  FOR v_case IN
    SELECT * FROM (VALUES
      -- Sunday 23:59 and Monday 0:01 in winter.
      ('week', '2026-12-27 22:59+00', '2026-12-20 23:00+00', '2026-12-27 23:00+00'),
      ('week', '2026-12-27 23:01+00', '2026-12-27 23:00+00', '2027-01-03 23:00+00'),
      -- The week with 25 hours on its last day.
      ('week', '2026-10-21 12:00+00', '2026-10-18 22:00+00', '2026-10-25 23:00+00'),
      ('month', '2027-03-31 21:59+00', '2027-02-28 23:00+00', '2027-03-31 22:00+00'),
      ('month', '2027-03-31 22:00+00', '2027-03-31 22:00+00', '2027-04-30 22:00+00'),
      ('day', '2026-12-26 23:30+00', '2026-12-26 23:00+00', '2026-12-27 23:00+00'),
      ('all', '2026-12-26 23:30+00', NULL, NULL)
    ) AS c(period, at, starts_at, ends_at)
  LOOP
    SELECT * INTO v_bounds FROM public.period_bounds(v_case.period, v_case.at::timestamptz);
    IF (v_bounds.starts_at, v_bounds.ends_at)
       IS DISTINCT FROM (v_case.starts_at::timestamptz, v_case.ends_at::timestamptz) THEN
      RAISE EXCEPTION 'wrong % of %: %', v_case.period, v_case.at, v_bounds;
    END IF;
  END LOOP;
END;
$$;

-- ---------------------------------------------------------------------------
-- Rules
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_answer jsonb;
  v_me jsonb;
  v_week record;
BEGIN
  IF pg_temp.board('a', 'week', 'everyone') -> 'entries' <> '[]'
     OR pg_temp.board('a', 'week', 'everyone') -> 'me' ->> 'rank' IS NOT NULL THEN
    RAISE EXCEPTION 'wrong empty list';
  END IF;

  -- a: +100 from 3. b and c: the same from 4, d: +100 from 6 with the same rate.
  -- e: the highest result, but from 2 tickets, a refunded and an open one.
  PERFORM pg_temp.ticket('a', 'won', 100, 300), pg_temp.ticket('a', 'lost', 50, 0),
          pg_temp.ticket('a', 'lost', 50, 0);
  PERFORM pg_temp.ticket(u, 'won', 100, 200), pg_temp.ticket(u, 'won', 100, 200),
          pg_temp.ticket(u, 'lost', 50, 0), pg_temp.ticket(u, 'lost', 50, 0)
     FROM unnest(ARRAY['b', 'c']) AS u;
  PERFORM pg_temp.ticket('d', 'won', 100, 200), pg_temp.ticket('d', 'won', 100, 200),
          pg_temp.ticket('d', 'won', 100, 200), pg_temp.ticket('d', 'lost', 100, 0),
          pg_temp.ticket('d', 'lost', 50, 0), pg_temp.ticket('d', 'lost', 50, 0);
  PERFORM pg_temp.ticket('e', 'won', 100, 900), pg_temp.ticket('e', 'won', 100, 900),
          pg_temp.ticket('e', 'refunded', 100, 100), pg_temp.ticket('e', 'open', 100, NULL);

  -- Equal results: the rate decides, then the number of tickets, then a shared rank.
  PERFORM pg_temp.expect('a', 'week', 'everyone', '1d 2b 2c 4a');
  PERFORM pg_temp.expect('e', 'month', 'everyone', '1d 2b 2c 4a');

  v_me := pg_temp.board('e', 'week', 'everyone') -> 'me';
  IF v_me ->> 'rank' IS NOT NULL OR v_me @> '{"net": 1600, "won": 2, "lost": 0}' IS NOT TRUE THEN
    RAISE EXCEPTION 'wrong own row below the minimum: %', v_me;
  END IF;

  -- The minimum is a setting. The same number is on the profile.
  UPDATE public.app_settings SET value = 2 WHERE key = 'leaderboard_min_tickets';
  PERFORM pg_temp.expect('e', 'all', 'everyone', '1e 2d 3b 3c 5a');
  v_answer := pg_temp.board('e', 'all', 'everyone');
  IF (v_answer ->> 'min_tickets')::integer <> 2
     OR v_answer #> '{entries,0}' IS DISTINCT FROM v_answer -> 'me'
     OR v_answer #> '{entries,0}' IS DISTINCT FROM jsonb_build_object(
          'rank', 1, 'user_id', pg_temp.uid('e'), 'nickname', 'rank_test_e',
          'avatar_key', 'default', 'net', 1600, 'won', 2, 'lost', 0)
     OR public.ticket_stats(pg_temp.uid('e')) -> 'net' <> v_answer #> '{me,net}' THEN
    RAISE EXCEPTION 'wrong answer: %', v_answer;
  END IF;
  UPDATE public.app_settings SET value = 3 WHERE key = 'leaderboard_min_tickets';

  -- A bonus does not change anything.
  v_answer := pg_temp.board('a', 'all', 'everyone') -> 'entries';
  PERFORM public.post_coin_transaction(pg_temp.uid('a'), 'daily_bonus', 5000, 'leaderboard');
  IF pg_temp.board('a', 'all', 'everyone') -> 'entries' <> v_answer THEN
    RAISE EXCEPTION 'a bonus moved the list';
  END IF;

  -- The settlement decides the period, its first moment included.
  SELECT * INTO v_week FROM public.period_bounds('week', now());
  UPDATE public.tickets SET settled_at = v_week.starts_at WHERE user_id = pg_temp.uid('d');
  UPDATE public.tickets SET settled_at = v_week.starts_at - interval '1 second'
   WHERE user_id = pg_temp.uid('b');
  PERFORM pg_temp.expect('a', 'week', 'everyone', '1d 2c 3a');
  PERFORM pg_temp.expect('a', 'all', 'everyone', '1d 2b 2c 4a');
END;
$$;

-- ---------------------------------------------------------------------------
-- Who sees whom
-- ---------------------------------------------------------------------------
INSERT INTO public.friends (user_id, friend_id, status) VALUES
  (pg_temp.uid('a'), pg_temp.uid('b'), 'accepted'),
  (pg_temp.uid('d'), pg_temp.uid('a'), 'accepted'),
  (pg_temp.uid('a'), pg_temp.uid('c'), 'pending');

DO $$
BEGIN
  PERFORM pg_temp.expect('a', 'all', 'friends', '1d 2b 3a');
  PERFORM pg_temp.expect('b', 'all', 'friends', '1b 2a');
  -- Without friends only the own row.
  PERFORM pg_temp.expect('c', 'all', 'friends', '1c');

  -- d becomes private: on the own list and on those of friends only.
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid('d')::text, true);
  PERFORM public.set_private_profile(true);
  PERFORM pg_temp.expect('e', 'all', 'everyone', '1b 1c 3a');
  PERFORM pg_temp.expect('a', 'all', 'everyone', '1b 1c 3a');
  PERFORM pg_temp.expect('a', 'all', 'friends', '1d 2b 3a');
  PERFORM pg_temp.expect('d', 'all', 'everyone', '1d 2b 2c 4a');

  -- Hidden from friends too.
  UPDATE public.profile_visibility SET rank = 'only_me' WHERE user_id = pg_temp.uid('d');
  PERFORM pg_temp.expect('a', 'all', 'friends', '1b 2a');
  PERFORM pg_temp.expect('d', 'all', 'friends', '1d 2a');

  -- Blocked: neither sees the other, and nobody else notices.
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid('a')::text, true);
  PERFORM public.block_user(pg_temp.uid('b'));
  PERFORM pg_temp.expect('a', 'all', 'everyone', '1c 2a');
  PERFORM pg_temp.expect('b', 'all', 'everyone', '1b 1c');
  PERFORM pg_temp.expect('a', 'all', 'friends', '1a');
  PERFORM pg_temp.expect('c', 'all', 'everyone', '1b 1c 3a');
END;
$$;

-- ---------------------------------------------------------------------------
-- A long list ends at 100, the own row is still there
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_answer jsonb;
BEGIN
  INSERT INTO auth.users (id, raw_user_meta_data)
  SELECT ('d3000000-0000-0000-0000-' || lpad(i::text, 12, '0'))::uuid,
         jsonb_build_object('nickname', 'rank_many_' || i, 'avatar_key', 'default',
                            'consents', '["adult","terms","privacy"]'::jsonb)
    FROM generate_series(1, 105) AS i;
  INSERT INTO public.tickets
    (user_id, request_id, stake, total_odds, potential_payout, payout_max,
     postponed_wait_hours, status, payout, settled_at)
  SELECT ('d3000000-0000-0000-0000-' || lpad(i::text, 12, '0'))::uuid, gen_random_uuid(),
         10, 200, 2000, 100000, 48, 'won', 1000 + i, now()
    FROM generate_series(1, 105) AS i, generate_series(1, 3);

  v_answer := pg_temp.board('a', 'week', 'everyone');
  IF jsonb_array_length(v_answer -> 'entries') <> 100
     OR v_answer #>> '{entries,99,rank}' <> '100'
     OR (v_answer #>> '{me,rank}')::integer <= 105 THEN
    RAISE EXCEPTION 'wrong long list: % rows, own row %',
      jsonb_array_length(v_answer -> 'entries'), v_answer -> 'me';
  END IF;
END;
$$;

ROLLBACK;

\echo 'leaderboard checks: PASS'
