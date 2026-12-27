\echo 'badges checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('d6000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'badge_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('d6000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;

CREATE FUNCTION pg_temp.read_as(p_key text, p_of text DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  v_answer := public.get_badges(pg_temp.uid(p_of));
  RESET ROLE;
  RETURN v_answer;
END $$;

-- "code progress/threshold", with a star when earned.
CREATE FUNCTION pg_temp.summary(p_badges jsonb) RETURNS text LANGUAGE sql AS $$
  SELECT string_agg(format('%s %s/%s%s', b ->> 'code', b ->> 'progress', b ->> 'threshold',
                           CASE WHEN b ->> 'earned_at' IS NOT NULL THEN '*' END), ', ' ORDER BY n)
    FROM jsonb_array_elements(p_badges) WITH ORDINALITY AS x (b, n);
$$;

CREATE FUNCTION pg_temp.won_tip(p_key text, p_fixture bigint, p_odds numeric) RETURNS void LANGUAGE sql AS $$
  WITH k AS (
    INSERT INTO public.tickets (user_id, request_id, stake, total_odds, potential_payout,
                                payout_max, postponed_wait_hours)
      VALUES (pg_temp.uid(p_key), gen_random_uuid(), 10, 2, 20, 1000, 48) RETURNING id)
  INSERT INTO public.ticket_tips (ticket_id, fixture_id, outcome, odds, original_kickoff_at, status)
  SELECT k.id, p_fixture, 'home', p_odds, now() - interval '5 hours', 'won' FROM k;
$$;

DO $$
DECLARE
  v_role text;
  v_object text;
BEGIN
  IF public.app_setting('badges_enabled') <> 0 THEN
    RAISE EXCEPTION 'badges must start switched off';
  END IF;
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    FOREACH v_object IN ARRAY ARRAY['badges', 'user_badges'] LOOP
      IF has_table_privilege(v_role, 'public.' || v_object, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE') THEN
        RAISE EXCEPTION '% can access %', v_role, v_object;
      END IF;
    END LOOP;
    FOREACH v_object IN ARRAY ARRAY['award_badges(uuid)', 'badge_progress(public.badges, uuid)'] LOOP
      IF has_function_privilege(v_role, 'public.' || v_object, 'EXECUTE') THEN
        RAISE EXCEPTION '% can call %', v_role, v_object;
      END IF;
    END LOOP;
  END LOOP;
  IF has_function_privilege('anon', 'public.get_badges(uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon can read badges';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM cron.job WHERE active AND jobname = 'award-badges') THEN
    RAISE EXCEPTION 'the scheduled job is missing';
  END IF;
END;
$$;

UPDATE public.leagues SET is_enabled = false;
INSERT INTO public.leagues (id, name, sort_order) VALUES (-1, 'First', 1);
-- Home wins: 2-1 after 0-1, 3-1, 1-0, 4-0.
INSERT INTO public.fixtures
  (id, league_id, season, kickoff_at, status, home_team, away_team, home_goals, away_goals)
SELECT -n, -1, 2026, now() - interval '5 hours', 'FT', 'A', 'B',
       (ARRAY[2, 3, 1, 4])[n], (ARRAY[1, 1, 0, 0])[n]
  FROM generate_series(1, 4) AS n;
INSERT INTO public.fixture_details (fixture_id, status, halftime_home, halftime_away, synced_at)
  VALUES (-1, 'FT', 0, 1, now());

DO $$
DECLARE
  v_answer text;
  v_a uuid := pg_temp.uid('a');
BEGIN
  PERFORM pg_temp.won_tip('a', -1, 3.5), pg_temp.won_tip('a', -1, 3.5),
          pg_temp.won_tip('a', -2, 2), pg_temp.won_tip('a', -3, 3), pg_temp.won_tip('a', -4, 2);
  IF public.award_badges() <> 0 OR pg_temp.read_as('a') IS NOT NULL
     OR EXISTS (SELECT 1 FROM public.user_badges) THEN
    RAISE EXCEPTION 'something works while switched off';
  END IF;

  -- Badges of switched-off features are not offered. A match counts once.
  UPDATE public.app_settings SET value = 1 WHERE key = 'badges_enabled';
  IF public.award_badges() <> 1 OR public.award_badges() <> 0 THEN
    RAISE EXCEPTION 'not awarded exactly once';
  END IF;
  v_answer := pg_temp.summary(pg_temp.read_as('a'));
  IF v_answer IS DISTINCT FROM 'first_hit 1/1*, hits_25 4/25, hits_100 4/100, long_odds 2/3, '
       'goal_feast 2/3, tasks_10 0/10, tasks_50 0/50, challenge_wins_5 0/5' THEN
    RAISE EXCEPTION 'wrong badges: %', v_answer;
  END IF;
  IF public.total_xp(v_a) <> 20
     OR (SELECT string_agg(code || amount, ',') FROM public.user_events
          WHERE user_id = v_a AND type = 'badge_earned') IS DISTINCT FROM 'first_hit20' THEN
    RAISE EXCEPTION 'wrong reward';
  END IF;

  -- The longest streak: r r w r r r, void and skipped days do not break it.
  UPDATE public.app_settings SET value = 1 WHERE key IN ('daily_question_enabled', 'match_data_enabled');
  INSERT INTO public.daily_questions (day, fixture_id, kind, closes_at, status, correct_answer, settled_at)
  SELECT date '2026-01-01' + n, -1, 'both_score', now(),
         CASE n WHEN 5 THEN 'void' ELSE 'settled' END, CASE n WHEN 5 THEN NULL ELSE 'yes' END, now()
    FROM generate_series(1, 9) AS n;
  INSERT INTO public.daily_question_answers (question_id, user_id, answer)
  SELECT id, v_a, CASE day - date '2026-01-01' WHEN 3 THEN 'no' ELSE 'yes' END
    FROM public.daily_questions WHERE day - date '2026-01-01' IN (1, 2, 3, 4, 5, 7, 8);
  -- Four finished tasks.
  INSERT INTO public.xp_ledger (user_id, source, reference_id, amount)
  SELECT v_a, 'task', 'badge-test-' || n, 10 FROM generate_series(1, 4) AS n;
  v_answer := pg_temp.summary(pg_temp.read_as('a'));
  IF v_answer IS DISTINCT FROM 'first_hit 1/1*, hits_25 4/25, hits_100 4/100, long_odds 2/3, '
       'goal_feast 2/3, comeback 1/3, tasks_10 4/10, tasks_50 4/50, streak_3 3/3*, streak_7 3/7, '
       'streak_15 3/15, challenge_wins_5 0/5' THEN
    RAISE EXCEPTION 'wrong badges with everything on: %', v_answer;
  END IF;

  -- An earned badge stays when its feature is switched off.
  UPDATE public.app_settings SET value = 0 WHERE key = 'daily_question_enabled';
  v_answer := pg_temp.summary(pg_temp.read_as('b', 'a'));
  IF v_answer IS DISTINCT FROM 'first_hit 1/1*, streak_3 3/3*' THEN
    RAISE EXCEPTION 'others see something else: %', v_answer;
  END IF;

  PERFORM set_config('request.jwt.claim.sub', v_a::text, true);
  PERFORM public.set_private_profile(true);
  IF pg_temp.read_as('b', 'a') IS NOT NULL OR pg_temp.read_as('a') IS NULL THEN
    RAISE EXCEPTION 'wrong visibility of a private profile';
  END IF;
END;
$$;

-- A won challenge counts for the winner only.
DO $$
DECLARE
  v_badge public.badges;
  v_id uuid;
BEGIN
  SELECT * INTO v_badge FROM public.badges WHERE code = 'challenge_wins_5';
  INSERT INTO public.challenges (created_by, request_id, postponed_wait_hours, status, closed_at, winner_side)
    VALUES (pg_temp.uid('a'), gen_random_uuid(), 48, 'finished', now(), 1) RETURNING id INTO v_id;
  INSERT INTO public.challenge_participants (challenge_id, user_id, side)
    VALUES (v_id, pg_temp.uid('a'), 1), (v_id, pg_temp.uid('b'), 2);
  IF public.badge_progress(v_badge, pg_temp.uid('a')) <> 1
     OR public.badge_progress(v_badge, pg_temp.uid('b')) <> 0 THEN
    RAISE EXCEPTION 'wrong challenge wins';
  END IF;
END;
$$;

ROLLBACK;
\echo 'badges checks: PASS'
