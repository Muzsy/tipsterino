\echo 'daily question checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('d5000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'question_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('d5000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;

CREATE FUNCTION pg_temp.read_as(p_key text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  v_answer := public.get_daily_question();
  RESET ROLE;
  RETURN v_answer;
END $$;

-- 'ok' or the message of the error.
CREATE FUNCTION pg_temp.answer_as(p_key text, p_question bigint, p_answer text) RETURNS text
  LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  PERFORM public.answer_daily_question(p_question, p_answer);
  RESET ROLE;
  RETURN 'ok';
EXCEPTION WHEN OTHERS THEN
  RETURN sqlerrm;
END $$;

-- When the daily task about the question and the first step close.
CREATE FUNCTION pg_temp.closes_as(p_key text) RETURNS timestamptz[] LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  v_answer := public.get_tasks();
  RESET ROLE;
  RETURN ARRAY[
    (jsonb_path_query_first(v_answer, '$.tasks[*] ? (@.metric == "question_hits" && @.period == "day")')
       ->> 'closes_at')::timestamptz,
    (jsonb_path_query_first(v_answer, '$.first_steps[*] ? (@.code == "daily_question")')
       ->> 'closes_at')::timestamptz];
END $$;

UPDATE public.leagues SET is_enabled = false;
INSERT INTO public.leagues (id, name, sort_order) VALUES (-1, 'First', 1), (-2, 'Second', 2);

-- ---------------------------------------------------------------------------
-- Privileges and starting state
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_role text;
  v_object text;
BEGIN
  IF public.app_setting('daily_question_enabled') <> 0 THEN
    RAISE EXCEPTION 'the daily question must start switched off';
  END IF;
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    FOREACH v_object IN ARRAY ARRAY['daily_questions', 'daily_question_answers'] LOOP
      IF has_table_privilege(v_role, 'public.' || v_object, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE') THEN
        RAISE EXCEPTION '% can access %', v_role, v_object;
      END IF;
    END LOOP;
    FOREACH v_object IN ARRAY ARRAY[
      'open_daily_question(timestamptz)', 'settle_daily_questions()',
      'daily_question_result(text, bigint)', 'daily_question_streak(uuid)',
      'daily_question_to_json(public.daily_questions, uuid)', 'daily_question_closes_at(uuid)'
    ] LOOP
      IF has_function_privilege(v_role, 'public.' || v_object, 'EXECUTE') THEN
        RAISE EXCEPTION '% can call %', v_role, v_object;
      END IF;
    END LOOP;
  END LOOP;
  IF has_function_privilege('anon', 'public.get_daily_question()', 'EXECUTE')
     OR has_function_privilege('anon', 'public.answer_daily_question(bigint, text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon can use the daily question';
  END IF;
  IF (SELECT count(*) FROM cron.job WHERE active
        AND jobname IN ('open-daily-question', 'settle-daily-questions')) <> 2 THEN
    RAISE EXCEPTION 'a scheduled job is missing';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Asking: one a day, only what the match will answer. 2031-01-06 is a Monday.
-- ---------------------------------------------------------------------------
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team) VALUES
  (-1, -1, 2030, '2031-01-06 12:00+00', 'NS', 'Early', 'B'),
  (-2, -1, 2030, '2031-01-06 19:00+00', 'NS', 'Late', 'B'),
  (-3, -2, 2030, '2031-01-06 20:00+00', 'NS', 'Second league', 'B'),
  (-4, -1, 2030, '2031-01-06 23:30+00', 'NS', 'Next day in Hungary', 'B'),
  (-5, -1, 2030, '2030-12-20 19:00+00', 'FT', 'Has details', 'B');

DO $$
DECLARE
  v_now timestamptz := '2031-01-06 08:00+00';
  v_question public.daily_questions;
  v_kinds text[];
BEGIN
  PERFORM public.open_daily_question(v_now);
  IF EXISTS (SELECT 1 FROM public.daily_questions) OR pg_temp.read_as('a') IS NOT NULL THEN
    RAISE EXCEPTION 'something works while switched off';
  END IF;

  UPDATE public.app_settings SET value = 1 WHERE key = 'daily_question_enabled';
  PERFORM public.open_daily_question(v_now);
  PERFORM public.open_daily_question(v_now + interval '1 hour');
  SELECT * INTO STRICT v_question FROM public.daily_questions;
  IF (v_question.day, v_question.fixture_id, v_question.closes_at)
     IS DISTINCT FROM (date '2031-01-06', -2::bigint, timestamptz '2031-01-06 19:00+00') THEN
    RAISE EXCEPTION 'wrong question: %', v_question;
  END IF;

  -- Without details only the goals can be asked, with them every kind gets its turn.
  FOR i IN 1..8 LOOP
    IF i = 3 THEN
      UPDATE public.app_settings SET value = 1 WHERE key = 'match_data_enabled';
      INSERT INTO public.fixture_details (fixture_id, status, halftime_home, halftime_away, statistics, synced_at)
        VALUES (-5, 'FT', 0, 0, '{}', now());
    END IF;
    UPDATE public.daily_questions SET day = day - 1;
    PERFORM public.open_daily_question(v_now);
  END LOOP;
  SELECT array_agg(kind ORDER BY day) INTO v_kinds FROM public.daily_questions;
  IF NOT v_kinds[1:3] <@ ARRAY['both_score', 'three_goals']
     OR (SELECT count(DISTINCT k) FROM unnest(v_kinds[4:9]) AS k) <> 6 THEN
    RAISE EXCEPTION 'wrong kinds: %', v_kinds;
  END IF;
  DELETE FROM public.daily_questions;

  -- An evening match of another league comes before an earlier one of the first league.
  UPDATE public.fixtures SET status = 'PST' WHERE id = -2;
  PERFORM public.open_daily_question(v_now);
  IF (SELECT fixture_id FROM public.daily_questions) <> -3 THEN
    RAISE EXCEPTION 'the question is not about the evening match';
  END IF;
  DELETE FROM public.daily_questions;
  -- Without an evening match the latest one.
  UPDATE public.fixtures SET kickoff_at = '2031-01-06 14:00+00' WHERE id = -3;
  PERFORM public.open_daily_question(v_now);
  IF (SELECT fixture_id FROM public.daily_questions) <> -3 THEN
    RAISE EXCEPTION 'the question is not about the latest match';
  END IF;
  DELETE FROM public.daily_questions;

  -- Too late for a match of the day.
  PERFORM public.open_daily_question('2031-01-06 21:00+00');
  IF EXISTS (SELECT 1 FROM public.daily_questions) THEN
    RAISE EXCEPTION 'a question about another day';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- What the match answers
-- ---------------------------------------------------------------------------
INSERT INTO public.fixtures
  (id, league_id, season, kickoff_at, status, home_team, away_team, home_goals, away_goals)
VALUES
  (-11, -1, 2026, now() - interval '3 hours', 'FT', 'A', 'B', 2, 1),
  (-12, -1, 2026, now() - interval '3 hours', 'FT', 'A', 'B', 2, 0),
  (-13, -1, 2026, now() - interval '3 hours', 'AET', 'A', 'B', 1, 1),
  (-14, -1, 2026, now() - interval '3 hours', 'FT', 'No details', 'B', 0, 0),
  (-15, -1, 2026, now() - interval '3 hours', 'NS', 'Not over', 'B', NULL, NULL);
INSERT INTO public.fixture_details (fixture_id, status, halftime_home, halftime_away, statistics, synced_at) VALUES
  (-11, 'FT', 0, 0, '{"home": {"shots_on": 5, "corners": 4}, "away": {"shots_on": 7, "corners": 4}}', now()),
  (-12, 'FT', 1, 0, '{"home": {"shots_on": 5, "corners": 8}, "away": {"shots_on": 2, "corners": 2}}', now()),
  (-13, 'AET', 1, 0, '{"home": {"shots_on": 5, "corners": 8}, "away": {"shots_on": 2, "corners": 2}}', now());

DO $$
DECLARE
  v_row record;
  v_actual text;
BEGIN
  FOR v_row IN
    SELECT * FROM (VALUES
      (-11, 'no yes yes away draw no'),
      (-12, 'yes no no home home yes'),
      (-13, 'yes yes no - - -'),
      (-14, '- no no - - -'),
      (-15, '- - - - - -')) AS v (id, expected)
  LOOP
    SELECT string_agg(coalesce(public.daily_question_result(k.kind, v_row.id), '-'), ' ' ORDER BY k.n)
      INTO v_actual
      FROM unnest(ARRAY['first_half_goal', 'both_score', 'three_goals',
                        'more_shots_on', 'more_corners', 'ten_corners']) WITH ORDINALITY AS k (kind, n);
    IF v_actual <> v_row.expected THEN
      RAISE EXCEPTION 'match %: % instead of %', v_row.id, v_actual, v_row.expected;
    END IF;
  END LOOP;
END;
$$;

-- ---------------------------------------------------------------------------
-- Answering, settling, streaks
-- ---------------------------------------------------------------------------
INSERT INTO public.friends (user_id, friend_id, status)
  VALUES (pg_temp.uid('a'), pg_temp.uid('b'), 'accepted');

DO $$
DECLARE
  v_today date := (now() AT TIME ZONE 'Europe/Budapest')::date;
  v_id bigint;
  v_old bigint;
  v_answer jsonb;
BEGIN
  UPDATE public.app_settings SET value = 1 WHERE key = 'first_steps_enabled';
  DELETE FROM public.task_rounds;
  INSERT INTO public.task_rounds (task_code, starts_at, ends_at)
    SELECT 'daily_question_hit', b.starts_at, b.ends_at FROM public.period_bounds('day', now()) b;
  INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
    VALUES (-20, -1, 2026, now() + interval '2 hours', 'NS', 'Home', 'Away');
  INSERT INTO public.daily_questions (day, fixture_id, kind, closes_at)
    VALUES (v_today, -20, 'both_score', now() + interval '2 hours') RETURNING id INTO v_id;

  -- The tasks and the first step know when it closes. Reading them credits steps, so not
  -- by the ones whose XP is checked below.
  IF pg_temp.closes_as('c') IS DISTINCT FROM ARRAY[now() + interval '2 hours', now() + interval '2 hours'] THEN
    RAISE EXCEPTION 'wrong closing of an open question: %', pg_temp.closes_as('c');
  END IF;

  IF pg_temp.answer_as('a', v_id, 'home') <> 'invalid_answer'
     OR pg_temp.answer_as('a', v_id, NULL) <> 'invalid_answer'
     OR pg_temp.answer_as('a', -1, 'yes') <> 'question_not_found'
     OR pg_temp.answer_as('a', v_id, 'no') <> 'ok'
     OR pg_temp.answer_as('a', v_id, 'yes') <> 'ok'
     OR pg_temp.answer_as('b', v_id, 'no') <> 'ok' THEN
    RAISE EXCEPTION 'wrong reaction to an answer';
  END IF;
  v_answer := pg_temp.read_as('a');
  IF v_answer -> 'question' @> '{"kind": "both_score", "options": ["yes", "no"], "my_answer": "yes",
                                 "status": "open", "correct_answer": null, "home_team": "Home"}' IS NOT TRUE
     OR v_answer ->> 'previous' IS NOT NULL OR (v_answer ->> 'streak')::integer <> 0 THEN
    RAISE EXCEPTION 'wrong open question: %', v_answer;
  END IF;

  -- Brought forward: closed by the new kickoff, but not settled yet.
  UPDATE public.fixtures SET kickoff_at = now() - interval '1 minute' WHERE id = -20;
  IF pg_temp.answer_as('b', v_id, 'yes') <> 'question_closed' OR public.settle_daily_questions() <> 0 THEN
    RAISE EXCEPTION 'answered after the kickoff, or settled without a result';
  END IF;
  IF public.daily_question_closes_at(pg_temp.uid('a')) IS NOT NULL
     OR pg_temp.closes_as('c') IS DISTINCT FROM ARRAY[now() - interval '1 minute', now() - interval '1 minute'] THEN
    RAISE EXCEPTION 'wrong closing after the kickoff';
  END IF;

  UPDATE public.daily_questions SET closes_at = now() - interval '2 hours' WHERE id = v_id;
  UPDATE public.fixtures SET status = 'FT', home_goals = 1, away_goals = 1 WHERE id = -20;
  IF public.settle_daily_questions() <> 1 OR public.settle_daily_questions() <> 0 THEN
    RAISE EXCEPTION 'not settled exactly once';
  END IF;
  IF public.total_xp(pg_temp.uid('a')) <> 10 OR public.total_xp(pg_temp.uid('b')) <> 0 THEN
    RAISE EXCEPTION 'wrong settlement';
  END IF;

  -- Four days: right, wrong, right, void, and one without an answer before today's.
  INSERT INTO public.daily_questions (day, fixture_id, kind, closes_at, status, correct_answer, settled_at)
  SELECT v_today - n, -11, 'both_score', now() - make_interval(days => n),
         CASE n WHEN 2 THEN 'void' ELSE 'settled' END,
         CASE n WHEN 2 THEN NULL ELSE 'yes' END, now()
    FROM generate_series(1, 5) AS n;
  INSERT INTO public.daily_question_answers (question_id, user_id, answer)
  SELECT q.id, pg_temp.uid('a'), CASE v_today - q.day WHEN 4 THEN 'no' ELSE 'yes' END
    FROM public.daily_questions q WHERE v_today - q.day BETWEEN 2 AND 5;

  v_answer := pg_temp.read_as('a');
  IF (v_answer ->> 'streak')::integer <> 2
     OR v_answer #>> '{previous,status}' <> 'void'
     OR v_answer -> 'friends' <> '[]' THEN
    RAISE EXCEPTION 'wrong streak: %', v_answer;
  END IF;

  -- The friend sees it, unless the profile is private.
  v_answer := pg_temp.read_as('b');
  IF v_answer #>> '{friends,0,nickname}' <> 'question_test_a'
     OR v_answer #>> '{friends,0,streak}' <> '2' THEN
    RAISE EXCEPTION 'the streak of a friend is missing: %', v_answer;
  END IF;
  IF pg_temp.read_as('c') -> 'friends' <> '[]' THEN
    RAISE EXCEPTION 'a stranger sees the streak';
  END IF;
  INSERT INTO public.profile_visibility (user_id, stats) VALUES (pg_temp.uid('a'), 'only_me')
    ON CONFLICT (user_id) DO UPDATE SET stats = 'only_me';
  IF pg_temp.read_as('b') -> 'friends' <> '[]' THEN
    RAISE EXCEPTION 'a private streak is visible';
  END IF;

  -- A match that is not played, or never gets its details, voids the question.
  DELETE FROM public.daily_questions;
  INSERT INTO public.daily_questions (day, fixture_id, kind, closes_at)
    VALUES (v_today - 1, -14, 'ten_corners', now() - interval '30 hours') RETURNING id INTO v_old;
  IF public.settle_daily_questions() <> 0 THEN
    RAISE EXCEPTION 'given up too early';
  END IF;
  UPDATE public.daily_questions SET closes_at = now() - interval '37 hours';
  PERFORM public.settle_daily_questions();
  IF (SELECT status FROM public.daily_questions WHERE id = v_old) <> 'void' THEN
    RAISE EXCEPTION 'a question without an answer stays open';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- The new tasks
-- ---------------------------------------------------------------------------
CREATE FUNCTION pg_temp.progress(p_code text) RETURNS bigint LANGUAGE sql AS $$
  SELECT coalesce(max(p.progress), 0)
    FROM public.tasks t
    CROSS JOIN LATERAL public.task_progress(
      t, now() - interval '3 days', now() + interval '1 day', pg_temp.uid('c')) p
   WHERE t.code = p_code;
$$;

DO $$
DECLARE
  v_ticket uuid;
  v_question bigint;
BEGIN
  INSERT INTO public.tickets
    (user_id, request_id, stake, total_odds, potential_payout, payout_max, postponed_wait_hours)
    VALUES (pg_temp.uid('c'), gen_random_uuid(), 10, 2, 20, 1000, 48) RETURNING id INTO v_ticket;
  -- 2–1 after 0–0 at half-time: three goals, and nobody was in the lead.
  INSERT INTO public.ticket_tips (ticket_id, fixture_id, outcome, odds, original_kickoff_at, status)
    VALUES (v_ticket, -11, 'home', 2, now(), 'won');
  IF pg_temp.progress('weekly_goal_feast') <> 0 OR pg_temp.progress('weekly_comeback') <> 0 THEN
    RAISE EXCEPTION 'an ordinary hit counts for a special task';
  END IF;
  UPDATE public.fixtures SET home_goals = 3 WHERE id = -11;
  UPDATE public.fixture_details SET halftime_away = 1 WHERE fixture_id = -11;
  IF pg_temp.progress('weekly_goal_feast') <> 1 OR pg_temp.progress('weekly_comeback') <> 1 THEN
    RAISE EXCEPTION 'a special hit does not count';
  END IF;

  INSERT INTO public.daily_questions (day, fixture_id, kind, closes_at, status, correct_answer, settled_at)
    VALUES ('2020-01-01', -11, 'both_score', now(), 'settled', 'yes', now()),
           ('2020-01-02', -11, 'both_score', now(), 'settled', 'no', now());
  INSERT INTO public.daily_question_answers (question_id, user_id, answer)
    SELECT id, pg_temp.uid('c'), 'yes' FROM public.daily_questions WHERE day < '2021-01-01';
  IF pg_temp.progress('weekly_question_answers') <> 2 OR pg_temp.progress('weekly_question_hits') <> 1 THEN
    RAISE EXCEPTION 'wrong count of answers';
  END IF;

  -- Offered only while their switch is on.
  UPDATE public.app_settings SET value = 20 WHERE key = 'tasks_per_week';
  DELETE FROM public.task_rounds;
  UPDATE public.app_settings SET value = 0 WHERE key = 'match_data_enabled';
  PERFORM public.open_task_rounds();
  IF (SELECT count(*) FROM public.task_rounds
       WHERE task_code IN ('weekly_question_answers', 'weekly_question_hits')) <> 2
     OR EXISTS (SELECT 1 FROM public.task_rounds
                 WHERE task_code IN ('weekly_goal_feast', 'weekly_comeback')) THEN
    RAISE EXCEPTION 'wrong tasks for the switches';
  END IF;

  DELETE FROM auth.users WHERE id = pg_temp.uid('c');
  IF EXISTS (SELECT 1 FROM public.daily_question_answers WHERE user_id = pg_temp.uid('c')) THEN
    RAISE EXCEPTION 'answers were left behind by a deleted account';
  END IF;
END;
$$;

ROLLBACK;

\echo 'daily question checks: PASS'
