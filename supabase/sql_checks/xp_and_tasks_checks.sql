\echo 'xp and tasks checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('d4000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'task_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('d4000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;

INSERT INTO public.leagues (id, name) SELECT -i, 'Task league ' || i FROM generate_series(1, 4) AS i;
-- Match -11 is in league -1 and so on; the second digit is the league.
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
SELECT -(10 * n + l), -l, 2026, now() + interval '1 minute', 'NS', 'Home', 'Away'
  FROM generate_series(1, 4) AS l, generate_series(1, 2) AS n;

-- p_tips: {"match": "outcome"}, all with the same odds.
CREATE FUNCTION pg_temp.ticket(p_key text, p_tips jsonb, p_status text DEFAULT 'open',
                               p_at timestamptz DEFAULT now(), p_odds numeric DEFAULT 2) RETURNS void
  LANGUAGE sql AS $$
  WITH k AS (
    INSERT INTO public.tickets
      (user_id, request_id, stake, total_odds, potential_payout, payout_max,
       postponed_wait_hours, created_at)
    VALUES (pg_temp.uid(p_key), gen_random_uuid(), 10, 2, 20, 1000, 48, p_at)
    RETURNING id
  )
  INSERT INTO public.ticket_tips (ticket_id, fixture_id, outcome, odds, original_kickoff_at, status)
  SELECT k.id, t.key::bigint, t.value, p_odds, p_at, p_status FROM k, jsonb_each_text(p_tips) AS t;
$$;

CREATE FUNCTION pg_temp.tasks_as(p_key text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  v_answer := public.get_tasks();
  RESET ROLE;
  RETURN v_answer;
END $$;

-- ---------------------------------------------------------------------------
-- Nobody can write XP or tasks
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_role text;
  v_object text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    FOREACH v_object IN ARRAY ARRAY['xp_ledger', 'tasks', 'task_rounds'] LOOP
      IF has_table_privilege(v_role, 'public.' || v_object, 'INSERT, UPDATE, DELETE, TRUNCATE')
         OR (v_role <> 'service_role' AND has_table_privilege(v_role, 'public.' || v_object, 'SELECT')) THEN
        RAISE EXCEPTION '% can access %', v_role, v_object;
      END IF;
    END LOOP;
    FOREACH v_object IN ARRAY ARRAY[
      'total_xp(uuid)', 'xp_level(bigint)', 'xp_for_level(integer)', 'open_task_rounds()',
      'award_tasks(uuid)', 'guard_xp_ledger_rewrite()',
      'task_progress(public.tasks, timestamptz, timestamptz, uuid)'
    ] LOOP
      IF has_function_privilege(v_role, 'public.' || v_object, 'EXECUTE') THEN
        RAISE EXCEPTION '% can call %', v_role, v_object;
      END IF;
    END LOOP;
  END LOOP;
  IF has_function_privilege('anon', 'public.get_tasks()', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon can call get_tasks';
  END IF;
  IF (SELECT count(*) FROM cron.job WHERE active
        AND jobname IN ('open-task-rounds', 'award-tasks')) <> 2 THEN
    RAISE EXCEPTION 'a scheduled job is missing';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Levels
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_step integer;
BEGIN
  IF (SELECT array_agg(public.xp_for_level(l) ORDER BY l) FROM generate_series(1, 5) AS l)
     <> '{0,100,300,600,1000}' THEN
    RAISE EXCEPTION 'wrong level limits';
  END IF;
  FOREACH v_step IN ARRAY ARRAY[1, 7, 100, 333] LOOP
    UPDATE public.app_settings SET value = v_step WHERE key = 'xp_level_step';
    IF EXISTS (
      SELECT 1 FROM generate_series(2, 200) AS l
       WHERE public.xp_level(public.xp_for_level(l)) <> l
          OR public.xp_level(public.xp_for_level(l) - 1) <> l - 1
    ) THEN
      RAISE EXCEPTION 'wrong level at a limit with step %', v_step;
    END IF;
  END LOOP;
  UPDATE public.app_settings SET value = 100 WHERE key = 'xp_level_step';
END;
$$;

-- ---------------------------------------------------------------------------
-- What counts
-- ---------------------------------------------------------------------------
CREATE FUNCTION pg_temp.progress(p_key text, p_metric text, p_outcome text DEFAULT NULL,
                                 p_min_odds numeric DEFAULT NULL) RETURNS bigint
  LANGUAGE plpgsql AS $$
DECLARE
  v_task public.tasks;
  v_one bigint;
  v_all bigint;
BEGIN
  v_task.metric := p_metric;
  v_task.outcome := p_outcome;
  v_task.min_odds := p_min_odds;
  SELECT progress INTO v_one FROM public.task_progress(
    v_task, '2026-01-05 23:00+00', '2026-01-12 23:00+00', pg_temp.uid(p_key));
  SELECT progress INTO v_all FROM public.task_progress(
    v_task, '2026-01-05 23:00+00', '2026-01-12 23:00+00') WHERE user_id = pg_temp.uid(p_key);
  IF v_one IS DISTINCT FROM v_all THEN
    RAISE EXCEPTION '%: % alone, % with everyone', p_metric, v_one, v_all;
  END IF;
  RETURN coalesce(v_one, 0);
END $$;

DO $$
DECLARE
  v_actual bigint[];
BEGIN
  -- a: two tickets on one Hungarian day, a third one after midnight; the last
  -- moment before the period and the first one after it do not count.
  PERFORM pg_temp.ticket('a', '{"-11": "home", "-21": "draw", "-12": "home"}', 'won', '2026-01-06 08:00+00');
  PERFORM pg_temp.ticket('a', '{"-11": "home", "-13": "away"}', 'won', '2026-01-06 22:30+00', 3.5);
  PERFORM pg_temp.ticket('a', '{"-22": "home"}', 'lost', '2026-01-06 23:30+00');
  PERFORM pg_temp.ticket('a', '{"-14": "home"}', 'won', '2026-01-05 22:59+00');
  PERFORM pg_temp.ticket('a', '{"-14": "home"}', 'won', '2026-01-12 23:00+00');
  -- b covers every outcome of a match, and has a void and an open tip.
  PERFORM pg_temp.ticket('b', '{"-11": "home"}', 'won', '2026-01-06 08:00+00');
  PERFORM pg_temp.ticket('b', '{"-11": "draw"}', 'lost', '2026-01-06 08:00+00');
  PERFORM pg_temp.ticket('b', '{"-12": "home"}', 'void', '2026-01-06 08:00+00');
  PERFORM pg_temp.ticket('b', '{"-13": "home"}', 'open', '2026-01-06 08:00+00');

  v_actual := ARRAY[
    pg_temp.progress('a', 'ticket_leagues'), pg_temp.progress('a', 'matches'),
    pg_temp.progress('a', 'leagues'), pg_temp.progress('a', 'active_days'),
    pg_temp.progress('a', 'hits'), pg_temp.progress('a', 'hits', 'draw'),
    pg_temp.progress('a', 'hits', NULL, 3), pg_temp.progress('a', 'matches', 'home'),
    pg_temp.progress('b', 'hits'), pg_temp.progress('b', 'ticket_leagues'),
    pg_temp.progress('c', 'matches')];
  IF v_actual <> '{2,5,3,2,4,1,2,3,0,1,0}' THEN
    RAISE EXCEPTION 'wrong progress: %', v_actual;
  END IF;
  DELETE FROM public.tickets WHERE user_id IN (pg_temp.uid('a'), pg_temp.uid('b'));
END;
$$;

-- ---------------------------------------------------------------------------
-- Rounds: three a day and three a week, all tasks get their turn
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_rounds bigint[];
BEGIN
  DELETE FROM public.task_rounds;
  PERFORM public.open_task_rounds();
  SELECT array_agg(id ORDER BY id) INTO v_rounds FROM public.task_rounds;
  PERFORM public.open_task_rounds();
  IF cardinality(v_rounds) <> 6
     OR v_rounds <> (SELECT array_agg(id ORDER BY id) FROM public.task_rounds)
     OR (SELECT count(*) FROM public.task_rounds r JOIN public.tasks t ON t.code = r.task_code
          CROSS JOIN LATERAL public.period_bounds(t.period, now()) b
          WHERE (r.starts_at, r.ends_at) = (b.starts_at, b.ends_at) AND t.period = 'day') <> 3 THEN
    RAISE EXCEPTION 'wrong rounds';
  END IF;

  -- Yesterday's daily tasks step back behind those not offered yet.
  UPDATE public.task_rounds r SET starts_at = r.starts_at - interval '1 day', ends_at = r.starts_at
    FROM public.tasks t WHERE t.code = r.task_code AND t.period = 'day';
  PERFORM public.open_task_rounds();
  IF (SELECT count(DISTINCT r.task_code) FROM public.task_rounds r
        JOIN public.tasks t ON t.code = r.task_code WHERE t.period = 'day') <> 6 THEN
    RAISE EXCEPTION 'some daily tasks did not get their turn';
  END IF;

  -- No match today: only tasks that can be done.
  DELETE FROM public.task_rounds;
  UPDATE public.fixtures SET status = 'PST' WHERE status = 'NS';
  PERFORM public.open_task_rounds();
  IF EXISTS (SELECT 1 FROM public.task_rounds r JOIN public.tasks t ON t.code = r.task_code
              WHERE t.metric = 'hits') THEN
    RAISE EXCEPTION 'an impossible task was offered';
  END IF;
  UPDATE public.fixtures SET status = 'NS' WHERE id < 0;
END;
$$;

-- ---------------------------------------------------------------------------
-- XP: once per round, with one notification
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_answer jsonb;
  v_day record;
  v_old bigint;
BEGIN
  -- Fixed rounds: one of today, one of this week, and one that ended yesterday.
  DELETE FROM public.task_rounds;
  SELECT * INTO v_day FROM public.period_bounds('day', now());
  INSERT INTO public.task_rounds (task_code, starts_at, ends_at)
    SELECT 'daily_matches', v_day.starts_at, v_day.ends_at;
  INSERT INTO public.task_rounds (task_code, starts_at, ends_at)
    SELECT 'weekly_leagues', b.starts_at, b.ends_at FROM public.period_bounds('week', now()) b;
  INSERT INTO public.task_rounds (task_code, starts_at, ends_at)
    VALUES ('daily_hit', v_day.starts_at - interval '1 day', v_day.starts_at)
    RETURNING id INTO v_old;

  PERFORM pg_temp.ticket('a', '{"-11": "home", "-12": "home"}');
  v_answer := pg_temp.tasks_as('a');
  IF v_answer - 'tasks' - 'first_steps' <> '{"xp": 0, "level": 1, "level_xp": 0, "next_level_xp": 100}'
     OR jsonb_array_length(v_answer -> 'tasks') <> 2
     OR v_answer #> '{tasks,0}' @> '{"period": "day", "progress": 2, "target": 3, "xp": 15, "completed": false}' IS NOT TRUE
     OR v_answer #> '{tasks,1}' @> '{"period": "week", "progress": 2, "target": 4, "completed": false}' IS NOT TRUE THEN
    RAISE EXCEPTION 'wrong unfinished tasks: %', v_answer;
  END IF;

  -- Finished while reading; progress does not run over the target.
  PERFORM pg_temp.ticket('a', '{"-13": "home", "-14": "home"}');
  v_answer := pg_temp.tasks_as('a');
  IF (v_answer ->> 'xp')::integer <> 65
     OR v_answer #> '{tasks,0}' @> '{"progress": 3, "completed": true}' IS NOT TRUE THEN
    RAISE EXCEPTION 'wrong finished tasks: %', v_answer;
  END IF;

  -- A match of yesterday is decided only now. The scheduled run finds it.
  PERFORM pg_temp.ticket('a', '{"-21": "home"}', 'won', v_day.starts_at - interval '1 hour');
  PERFORM public.award_tasks();
  IF NOT EXISTS (SELECT 1 FROM public.xp_ledger WHERE user_id = pg_temp.uid('a')
                  AND reference_id = v_old::text AND amount = 20) THEN
    RAISE EXCEPTION 'a late result gave no XP';
  END IF;

  -- Repeating changes nothing.
  PERFORM public.settle_tickets();
  IF public.award_tasks() <> 0 OR public.total_xp(pg_temp.uid('a')) <> 85
     OR (pg_temp.tasks_as('a') ->> 'xp')::integer <> 85
     OR (SELECT count(*) FROM public.user_events
          WHERE user_id = pg_temp.uid('a') AND type = 'task_completed') <> 3
     OR NOT EXISTS (SELECT 1 FROM public.user_events
          WHERE user_id = pg_temp.uid('a') AND code = 'weekly_leagues' AND amount = 50
            AND payload ->> 'title_hu' = 'Tippelj négy különböző bajnokság meccseire a héten') THEN
    RAISE EXCEPTION 'a repeat changed the XP or the notifications';
  END IF;
  IF (pg_temp.tasks_as('b') ->> 'xp')::integer <> 0 THEN
    RAISE EXCEPTION 'somebody else got XP';
  END IF;

  -- A disabled task disappears and gives nothing, what was earned stays.
  PERFORM pg_temp.ticket('c', '{"-11": "home", "-12": "home", "-13": "home"}');
  UPDATE public.tasks SET is_enabled = false WHERE code = 'daily_matches';
  IF jsonb_array_length(pg_temp.tasks_as('c') -> 'tasks') <> 1
     OR public.total_xp(pg_temp.uid('c')) <> 0 OR public.total_xp(pg_temp.uid('a')) <> 85 THEN
    RAISE EXCEPTION 'a disabled task is still running';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.app_settings_log WHERE source_table = 'tasks'
                  AND setting = 'daily_matches' AND field = 'is_enabled' AND new_value = 'false') THEN
    RAISE EXCEPTION 'the change of a task was not logged';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- The ledger is final, the level follows the privacy of the profile
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_sql text;
BEGIN
  FOREACH v_sql IN ARRAY ARRAY['UPDATE public.xp_ledger SET amount = 1', 'DELETE FROM public.xp_ledger'] LOOP
    BEGIN
      EXECUTE v_sql;
      RAISE EXCEPTION 'the ledger can be rewritten' USING ERRCODE = 'ZZ001';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
  END LOOP;

  INSERT INTO public.xp_ledger (user_id, source, reference_id, amount)
    VALUES (pg_temp.uid('a'), 'task', 'level check', 20);
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid('b')::text, true);
  IF public.get_profile(pg_temp.uid('a')) ->> 'level' <> '2' THEN
    RAISE EXCEPTION 'wrong level on the profile';
  END IF;
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid('a')::text, true);
  PERFORM public.set_private_profile(true);
  IF public.get_profile() ->> 'level' <> '2' THEN
    RAISE EXCEPTION 'the owner lost the level';
  END IF;
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid('b')::text, true);
  IF public.get_profile(pg_temp.uid('a')) ->> 'level' IS NOT NULL THEN
    RAISE EXCEPTION 'a private profile leaks the level';
  END IF;

  DELETE FROM auth.users WHERE id = pg_temp.uid('a');
  IF EXISTS (SELECT 1 FROM public.xp_ledger WHERE user_id = pg_temp.uid('a')) THEN
    RAISE EXCEPTION 'XP was left behind by a deleted account';
  END IF;
END;
$$;

ROLLBACK;

\echo 'xp and tasks checks: PASS'
