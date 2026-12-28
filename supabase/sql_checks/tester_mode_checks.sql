\echo 'tester mode checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('7e000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'tester_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c']) AS key;
INSERT INTO public.staff (user_id, role) VALUES ('7e000000-0000-0000-0000-00000000000a', 'admin');

-- Value of a setting as the app gets it: a player by key, or 'anon'.
CREATE FUNCTION pg_temp.seen_by(p_key text, p_setting text) RETURNS integer LANGUAGE plpgsql AS $$
DECLARE v_value integer;
BEGIN
  PERFORM set_config('request.jwt.claim.sub',
    CASE WHEN p_key <> 'anon' THEN '7e000000-0000-0000-0000-00000000000' || p_key ELSE '' END, true);
  PERFORM set_config('request.jwt.claim.role',
    CASE WHEN p_key = 'anon' THEN 'anon' ELSE 'authenticated' END, true);
  EXECUTE format('SET LOCAL ROLE %I', CASE WHEN p_key = 'anon' THEN 'anon' ELSE 'authenticated' END);
  v_value := (public.get_app_settings() ->> p_setting)::integer;
  RESET ROLE;
  RETURN v_value;
END $$;

-- A scheduled job has no user.
CREATE FUNCTION pg_temp.as_job() RETURNS void LANGUAGE sql AS $$
  SELECT set_config('request.jwt.claim.sub', '', true), set_config('request.jwt.claim.role', '', true);
$$;

DO $$
DECLARE
  v_a uuid := '7e000000-0000-0000-0000-00000000000a';
  v_b uuid := '7e000000-0000-0000-0000-00000000000b';
  v_c uuid := '7e000000-0000-0000-0000-00000000000c';
  v_seen text;
  v_value integer;
  v_function text;
BEGIN
  FOREACH v_function IN ARRAY ARRAY['public.is_tester(uuid)', 'public.setting_on_for(text, uuid)',
                                    'public.setting_on_for_all(text)', 'public.game_day(timestamptz)'] LOOP
    IF has_function_privilege('anon', v_function, 'EXECUTE')
       OR has_function_privilege('authenticated', v_function, 'EXECUTE') THEN
      RAISE EXCEPTION 'players can call %', v_function;
    END IF;
  END LOOP;

  -- What shows a player to others has no tester mode.
  IF EXISTS (SELECT 1 FROM public.app_settings
              WHERE tester_mode AND key IN ('feed_enabled', 'teams_enabled', 'push_enabled')) THEN
    RAISE EXCEPTION 'a shared feature has a tester mode';
  END IF;

  PERFORM set_config('request.jwt.claim.sub', v_a::text, true);
  PERFORM public.staff_set_tester(v_b, true), public.staff_set_tester(v_b, true);
  IF public.staff_get_user(v_b) ->> 'is_tester' <> 'true'
     OR public.staff_get_user(v_c) ->> 'is_tester' <> 'false'
     OR public.staff_change_setting('badges_enabled', 2) <> '{"done": true}'
     OR public.staff_change_setting('badges_enabled', 3) ->> 'reason' <> 'out_of_range' THEN
    RAISE EXCEPTION 'the admin page does not work';
  END IF;

  -- For testers and the staff it is on, for the rest off. The app never gets a 2.
  FOREACH v_value IN ARRAY ARRAY[0, 1, 2] LOOP
    UPDATE public.app_settings SET value = v_value WHERE key = 'badges_enabled';
    SELECT string_agg(pg_temp.seen_by(k, 'badges_enabled')::text, '' ORDER BY n) INTO v_seen
      FROM unnest(ARRAY['a', 'b', 'c', 'anon']) WITH ORDINALITY AS x (k, n);
    PERFORM pg_temp.as_job();
    v_seen := v_seen || public.app_setting('badges_enabled');
    IF v_seen <> (ARRAY['00000', '11111', '11001'])[v_value + 1] THEN
      RAISE EXCEPTION 'value % is seen as %', v_value, v_seen;
    END IF;
  END LOOP;
  -- A 2 elsewhere is a plain number.
  UPDATE public.app_settings SET value = 2 WHERE key = 'tasks_per_day';
  IF pg_temp.seen_by('c', 'tasks_per_day') <> 2 THEN
    RAISE EXCEPTION 'a number changed';
  END IF;

  -- The job gives badges only to the testers.
  PERFORM pg_temp.as_job();
  UPDATE public.badges SET threshold = 1 WHERE code = 'tasks_10';
  INSERT INTO public.xp_ledger (user_id, source, reference_id, amount)
    VALUES (v_b, 'task', 'tester-test', 10), (v_c, 'task', 'tester-test', 10);
  PERFORM public.award_badges();
  IF (SELECT array_agg(user_id) FROM public.user_badges WHERE user_id IN (v_b, v_c))
     IS DISTINCT FROM ARRAY[v_b] THEN
    RAISE EXCEPTION 'badges went to the wrong players';
  END IF;

  -- A task everyone would get waits until the feature is on for everyone.
  DELETE FROM public.task_rounds;
  UPDATE public.app_settings SET value = max_value WHERE key IN ('tasks_per_day', 'tasks_per_week');
  UPDATE public.app_settings SET value = 2 WHERE key = 'daily_question_enabled';
  PERFORM public.open_task_rounds();
  IF EXISTS (SELECT 1 FROM public.task_rounds r JOIN public.tasks t ON t.code = r.task_code
              WHERE t.requires_setting = 'daily_question_enabled') THEN
    RAISE EXCEPTION 'everyone got a task of a feature in tester mode';
  END IF;

  PERFORM set_config('request.jwt.claim.sub', v_a::text, true);
  PERFORM public.staff_set_tester(v_b, false);
  UPDATE public.app_settings SET value = 2 WHERE key = 'badges_enabled';
  IF pg_temp.seen_by('b', 'badges_enabled') <> 0 THEN
    RAISE EXCEPTION 'a removed tester still sees it';
  END IF;
END;
$$;

ROLLBACK;

\echo 'tester mode checks: PASS'
