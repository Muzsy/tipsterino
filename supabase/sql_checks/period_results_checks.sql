\echo 'period results checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

DELETE FROM public.tickets;
DELETE FROM public.closed_periods;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('e2000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'result_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c', 'd', 'e']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('e2000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.act_as(p_key text) RETURNS void LANGUAGE sql AS $$
  SELECT set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
$$;

INSERT INTO public.leagues (id, name) VALUES (-1, 'Result league');
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
  VALUES (-1, -1, 2026, now() - interval '9 days', 'FT', 'Home', 'Away');

-- One winning ticket with a tip, for each amount.
CREATE FUNCTION pg_temp.wins(p_key text, p_net integer[], p_odds numeric, p_at timestamptz) RETURNS void
  LANGUAGE sql AS $$
  WITH k AS (
    INSERT INTO public.tickets (user_id, request_id, stake, total_odds, potential_payout, payout_max,
                                postponed_wait_hours, status, payout, settled_at)
    SELECT pg_temp.uid(p_key), gen_random_uuid(), 10, 2, 1000, 100000, 48, 'won', 10 + n, p_at
      FROM unnest(p_net) AS n RETURNING id)
  INSERT INTO public.ticket_tips (ticket_id, fixture_id, outcome, odds, original_kickoff_at, status)
  SELECT id, -1, 'home', p_odds, p_at, 'won' FROM k;
$$;

DO $$
DECLARE
  v_role text;
  v_name text;
  v_week timestamptz := (SELECT starts_at FROM public.period_bounds('week', now())) - interval '1 second';
  v_answer jsonb;
  v_id bigint;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    FOREACH v_name IN ARRAY ARRAY['closed_periods', 'period_results'] LOOP
      IF has_table_privilege(v_role, 'public.' || v_name, 'SELECT, INSERT, UPDATE, DELETE') THEN
        RAISE EXCEPTION '% can access %', v_role, v_name;
      END IF;
    END LOOP;
    IF has_function_privilege(v_role, 'public.close_periods()', 'EXECUTE') THEN
      RAISE EXCEPTION '% can close a period', v_role;
    END IF;
  END LOOP;
  IF has_function_privilege('anon', 'public.get_month_winners()', 'EXECUTE')
     OR has_function_privilege('anon', 'public.get_medals(uuid)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.get_period_results()', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon can read results';
  END IF;

  -- a 1st, b 2nd, c has a private profile, d too few tickets, e only this week.
  UPDATE public.app_settings SET value = 3 WHERE key = 'leaderboard_min_tickets';
  PERFORM pg_temp.wins('a', ARRAY[30, 30, 30], 2.5, v_week), pg_temp.wins('b', ARRAY[20, 20, 20], 4, v_week),
          pg_temp.wins('c', ARRAY[90, 90, 90], 2, v_week), pg_temp.wins('d', ARRAY[500], 2, v_week),
          pg_temp.wins('e', ARRAY[50, 50, 50], 2, now());
  INSERT INTO public.profile_visibility (user_id, rank) VALUES (pg_temp.uid('c'), 'friends')
    ON CONFLICT (user_id) DO UPDATE SET rank = excluded.rank;
  INSERT INTO public.friends (user_id, friend_id, status)
    VALUES (pg_temp.uid('b'), pg_temp.uid('c'), 'accepted');

  UPDATE public.app_settings SET value = 0 WHERE key = 'period_results_enabled';
  PERFORM pg_temp.act_as('a');
  IF public.close_periods() <> 0 OR public.get_period_results() <> '[]' OR public.get_medals() IS NOT NULL THEN
    RAISE EXCEPTION 'something works while switched off';
  END IF;
  UPDATE public.app_settings SET value = 1 WHERE key = 'period_results_enabled';
  IF public.close_periods() <> 2 OR public.close_periods() <> 0 THEN
    RAISE EXCEPTION 'not closed exactly once';
  END IF;

  SELECT id INTO STRICT v_id FROM public.closed_periods WHERE period = 'week';
  IF (SELECT string_agg(right(p.nickname, 1) || coalesce(r.rank::text, '-'), ' ' ORDER BY p.nickname)
        FROM public.period_results r JOIN public.profiles p ON p.id = r.user_id
       WHERE r.closed_period_id = v_id) IS DISTINCT FROM 'a1 b2 c- d-'
     OR (SELECT players FROM public.closed_periods WHERE id = v_id) <> 2 THEN
    RAISE EXCEPTION 'wrong places';
  END IF;
  IF (SELECT string_agg(right(p.nickname, 1) || e.amount, ' ' ORDER BY p.nickname)
        FROM public.user_events e JOIN public.profiles p ON p.id = e.user_id
       WHERE e.type = 'medal' AND e.code = 'week') IS DISTINCT FROM 'a1 b2' THEN
    RAISE EXCEPTION 'wrong events';
  END IF;

  -- The card, with and without a friend who played.
  SET LOCAL ROLE authenticated;
  SELECT x INTO v_answer FROM jsonb_array_elements(public.get_period_results()) x WHERE x ->> 'period' = 'week';
  IF NOT v_answer @> '{"rank": 1, "players": 2, "net": 90, "won": 3, "lost": 0, "friends_winner": null,
       "best_tip": {"home_team": "Home", "outcome": "home", "odds": 2.5}}' THEN
    RAISE EXCEPTION 'wrong card: %', v_answer;
  END IF;
  PERFORM pg_temp.act_as('b');
  SELECT x INTO v_answer FROM jsonb_array_elements(public.get_period_results()) x WHERE x ->> 'period' = 'week';
  IF v_answer #>> '{friends_winner,nickname}' IS DISTINCT FROM 'result_test_c' THEN
    RAISE EXCEPTION 'wrong winner of the friends: %', v_answer;
  END IF;
  PERFORM public.hide_period_result(v_id);
  IF jsonb_path_exists(public.get_period_results(), '$[*] ? (@.period == "week")') THEN
    RAISE EXCEPTION 'a closed card is shown';
  END IF;
  PERFORM pg_temp.act_as('e');
  IF public.get_period_results() @> '[{"period": "week"}]' THEN
    RAISE EXCEPTION 'a card without a ticket';
  END IF;

  -- Medals, and the marks of the month.
  IF NOT public.get_medals(pg_temp.uid('a')) @> '[{"period": "week", "place": 1, "count": 1}]'
     OR public.get_medals(pg_temp.uid('d')) <> '[]' OR public.get_medals(pg_temp.uid('c')) IS NOT NULL THEN
    RAISE EXCEPTION 'wrong medals';
  END IF;
  RESET ROLE;
  DELETE FROM public.period_results r USING public.closed_periods c
   WHERE c.id = r.closed_period_id AND c.period = 'month';
  INSERT INTO public.period_results (closed_period_id, user_id, rank, net, won, lost)
  SELECT c.id, pg_temp.uid(k), n, 0, 3, 0
    FROM public.closed_periods c, unnest(ARRAY['a', 'b', 'c', 'd']) WITH ORDINALITY AS x (k, n)
   WHERE c.period = 'month';
  IF public.get_month_winners() <> jsonb_build_array(
       jsonb_build_object('user_id', pg_temp.uid('a'), 'place', 1),
       jsonb_build_object('user_id', pg_temp.uid('b'), 'place', 2)) THEN
    RAISE EXCEPTION 'wrong winners: %', public.get_month_winners();
  END IF;
END;
$$;

ROLLBACK;

\echo 'period results checks: PASS'
