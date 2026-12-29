\echo 'free tips in tasks checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('d7000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'free_tip_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('d7000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;

CREATE FUNCTION pg_temp.progress(p_metric text, p_key text DEFAULT 'a', p_min_odds numeric DEFAULT NULL)
RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE
  v_task public.tasks;
BEGIN
  v_task.metric := p_metric;
  v_task.min_odds := p_min_odds;
  RETURN coalesce((SELECT progress FROM public.task_progress(
    v_task, '2026-01-05 23:00+00', '2026-01-12 23:00+00', pg_temp.uid(p_key))), 0);
END $$;

INSERT INTO public.leagues (id, name) SELECT -i, 'Free league ' || i FROM generate_series(1, 6) AS i;
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
SELECT -i, -i, 2026, now() + interval '1 minute', 'NS', 'Home', 'Away' FROM generate_series(1, 6) AS i;

-- a: a hit against the machine, one for the team, one in a running challenge and
-- one in a challenge that nobody accepted. Match -1 is on a ticket too.
DO $$
DECLARE
  v_at timestamptz := '2026-01-07 12:00+00';
  v_round uuid;
  v_team uuid;
  v_id uuid;
  v_status text;
BEGIN
  INSERT INTO public.machine_rounds (week, postponed_wait_hours) VALUES ('2026-01-05', 48) RETURNING id INTO v_round;
  INSERT INTO public.machine_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at, result)
  VALUES (v_round, -1, 2, 3, 4, v_at, 'home'), (v_round, -2, 2, 3, 4, v_at, 'home');
  INSERT INTO public.machine_entries (round_id, user_id, submitted_at) VALUES (v_round, pg_temp.uid('a'), v_at);
  INSERT INTO public.machine_tips (round_id, user_id, fixture_id, outcome, submitted_at)
  VALUES (v_round, pg_temp.uid('a'), -1, 'home', v_at), (v_round, pg_temp.uid('a'), -2, 'away', v_at);

  INSERT INTO public.teams (name) VALUES ('Free tips') RETURNING id INTO v_team;
  INSERT INTO public.team_rounds (week, postponed_wait_hours) VALUES ('2026-01-05', 48) RETURNING id INTO v_round;
  INSERT INTO public.team_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at, result)
  VALUES (v_round, -3, 2, 3, 4, v_at, 'away');
  INSERT INTO public.team_entries (round_id, user_id, team_id, submitted_at)
  VALUES (v_round, pg_temp.uid('a'), v_team, v_at);
  INSERT INTO public.team_tips (round_id, user_id, fixture_id, outcome, submitted_at)
  VALUES (v_round, pg_temp.uid('a'), -3, 'away', v_at);

  FOREACH v_status IN ARRAY ARRAY['accepted', 'expired'] LOOP
    INSERT INTO public.challenges (created_by, request_id, status, postponed_wait_hours, closed_at)
    VALUES (pg_temp.uid('a'), gen_random_uuid(), v_status, 48, CASE v_status WHEN 'expired' THEN now() END) RETURNING id INTO v_id;
    INSERT INTO public.challenge_participants (challenge_id, user_id, side, joined_at)
    VALUES (v_id, pg_temp.uid('a'), 1, v_at), (v_id, pg_temp.uid('b'), 2, NULL);
    INSERT INTO public.challenge_fixtures (challenge_id, fixture_id, home, draw, away, original_kickoff_at, result)
    VALUES (v_id, CASE v_status WHEN 'accepted' THEN -4 ELSE -5 END, 2, 3, 4, v_at, 'home');
    INSERT INTO public.challenge_tips (challenge_id, user_id, fixture_id, outcome, submitted_at)
    VALUES (v_id, pg_temp.uid('a'), CASE v_status WHEN 'accepted' THEN -4 ELSE -5 END, 'home', v_at);
  END LOOP;

  INSERT INTO public.tickets (user_id, request_id, stake, total_odds, potential_payout, payout_max,
                              postponed_wait_hours, created_at)
  VALUES (pg_temp.uid('a'), gen_random_uuid(), 10, 2, 20, 1000, 48, v_at) RETURNING id INTO v_id;
  INSERT INTO public.ticket_tips (ticket_id, fixture_id, outcome, odds, original_kickoff_at, status)
  VALUES (v_id, -1, 'home', 2, v_at, 'won');
END $$;

DO $$
DECLARE
  v_actual bigint[];
  v_value integer;
BEGIN
  FOREACH v_value IN ARRAY ARRAY[0, 2, 1] LOOP
    UPDATE public.app_settings SET value = v_value WHERE key = 'free_tips_in_tasks';
    v_actual := ARRAY[
      pg_temp.progress('hits'), pg_temp.progress('hits', 'a', 3), pg_temp.progress('matches'),
      pg_temp.progress('leagues'), pg_temp.progress('ticket_leagues'), pg_temp.progress('active_days'),
      pg_temp.progress('games'), pg_temp.progress('game_hits'), pg_temp.progress('challenges'),
      pg_temp.progress('games', 'b')];
    -- Off, and for somebody who is no tester, only the ticket counts.
    IF v_actual <> (CASE v_value WHEN 1 THEN '{3,1,5,5,1,1,4,3,2,0}' ELSE '{1,0,1,1,1,1,4,3,2,0}' END)::bigint[] THEN
      RAISE EXCEPTION 'wrong progress with %: %', v_value, v_actual;
    END IF;
  END LOOP;

  -- Different tips on one match are no hit, in whichever games they are.
  UPDATE public.ticket_tips SET outcome = 'draw', status = 'lost' WHERE fixture_id = -1;
  IF pg_temp.progress('hits') <> 2 THEN
    RAISE EXCEPTION 'every outcome of a match was covered';
  END IF;
END $$;

-- One shared task a week, and then none that needs a friend.
DO $$
DECLARE
  v_week integer;
  v_shared text[] := '{}';
  v_codes text[];
BEGIN
  UPDATE public.app_settings SET value = 1 WHERE key IN ('free_tips_in_tasks', 'machine_enabled');
  DELETE FROM public.task_rounds;
  FOR v_week IN 1..6 LOOP
    PERFORM public.open_task_rounds();
    SELECT array_agg(t.code) FILTER (WHERE t.is_shared) INTO v_codes
      FROM public.task_rounds r JOIN public.tasks t ON t.code = r.task_code AND t.period = 'week'
     WHERE r.ends_at > now();
    IF cardinality(v_codes) IS DISTINCT FROM 1 THEN
      RAISE EXCEPTION 'week % has these shared tasks: %', v_week, v_codes;
    END IF;
    v_shared := v_shared || v_codes;
    IF (SELECT count(*) FROM public.task_rounds r JOIN public.tasks t ON t.code = r.task_code
         WHERE t.period = 'week' AND r.ends_at > now()) <> public.app_setting('tasks_per_week') THEN
      RAISE EXCEPTION 'wrong number of weekly tasks';
    END IF;
    UPDATE public.task_rounds SET starts_at = starts_at - interval '7 days', ends_at = ends_at - interval '7 days';
  END LOOP;
  IF (SELECT count(DISTINCT s) FROM unnest(v_shared) s) <> 3 THEN
    RAISE EXCEPTION 'the shared tasks do not take turns: %', v_shared;
  END IF;
  IF EXISTS (SELECT 1 FROM public.task_rounds WHERE task_code = 'weekly_challenge') THEN
    RAISE EXCEPTION 'a task that needs a friend was offered';
  END IF;

  -- Without the machine they are not offered.
  UPDATE public.app_settings SET value = 0 WHERE key = 'machine_enabled';
  PERFORM public.open_task_rounds();
  IF EXISTS (SELECT 1 FROM public.task_rounds r JOIN public.tasks t ON t.code = r.task_code
              WHERE t.is_shared AND r.ends_at > now()) THEN
    RAISE EXCEPTION 'a shared task was offered without the machine';
  END IF;
END $$;

DO $$
DECLARE
  v_role text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_table_privilege(v_role, 'public.all_tips', 'SELECT') THEN
      RAISE EXCEPTION '% can read the tips of everybody', v_role;
    END IF;
  END LOOP;
END $$;

-- The app opens the place of a task by what it counts.
DO $$
DECLARE
  v_task jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub',
                     (SELECT id::text FROM auth.users ORDER BY id LIMIT 1), true);
  FOR v_task IN SELECT * FROM jsonb_array_elements(public.get_tasks() -> 'tasks') LOOP
    IF NOT EXISTS (
      SELECT 1 FROM public.task_rounds r JOIN public.tasks t ON t.code = r.task_code
       WHERE r.id::text = v_task ->> 'id' AND t.metric = v_task ->> 'metric'
         AND t.is_shared = (v_task ->> 'is_shared')::boolean) THEN
      RAISE EXCEPTION 'a task does not say what it counts: %', v_task;
    END IF;
  END LOOP;
  IF v_task IS NULL THEN
    RAISE EXCEPTION 'there was no task to check';
  END IF;
END $$;

ROLLBACK;

\echo 'free tips in tasks checks: PASS'
