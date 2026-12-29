\echo 'first steps checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('f1000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'steps_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('f1000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;

-- "code" of the steps, with a star when done.
CREATE FUNCTION pg_temp.steps_of(p_key text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  v_answer := public.get_tasks() -> 'first_steps';
  RESET ROLE;
  RETURN (SELECT coalesce(string_agg((s ->> 'code') || CASE WHEN (s ->> 'completed')::boolean THEN '*' ELSE '' END,
                                     ' ' ORDER BY n), '')
            FROM jsonb_array_elements(v_answer) WITH ORDINALITY AS x (s, n));
END $$;

DO $$
DECLARE
  v_role text;
  v_name text;
  v_seen text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    FOREACH v_name IN ARRAY ARRAY['first_steps', 'first_steps_hidden'] LOOP
      IF has_table_privilege(v_role, 'public.' || v_name, 'SELECT, INSERT, UPDATE, DELETE') THEN
        RAISE EXCEPTION '% can access %', v_role, v_name;
      END IF;
    END LOOP;
    FOREACH v_name IN ARRAY ARRAY['award_first_steps(uuid)', 'first_steps_to_json(uuid)',
                                  'open_first_steps(uuid)', 'first_step_done(text, uuid)'] LOOP
      IF has_function_privilege(v_role, 'public.' || v_name, 'EXECUTE') THEN
        RAISE EXCEPTION '% can call %', v_role, v_name;
      END IF;
    END LOOP;
  END LOOP;

  UPDATE public.app_settings SET value = 0 WHERE key IN ('first_steps_enabled', 'daily_question_enabled',
                                                              'machine_enabled', 'teams_enabled');
  UPDATE public.app_settings SET value = 1 WHERE key = 'push_enabled';
  INSERT INTO public.friends (user_id, friend_id, status)
    VALUES (pg_temp.uid('a'), pg_temp.uid('b'), 'pending');
  IF pg_temp.steps_of('a') <> '' THEN
    RAISE EXCEPTION 'shown while switched off';
  END IF;

  UPDATE public.app_settings SET value = 1 WHERE key = 'first_steps_enabled';
  v_seen := pg_temp.steps_of('a');
  IF v_seen <> 'friend challenge ticket push' THEN
    RAISE EXCEPTION 'wrong steps: %', v_seen;
  END IF;

  -- Both friends get it, once.
  UPDATE public.friends SET status = 'accepted' WHERE user_id = pg_temp.uid('a');
  v_seen := pg_temp.steps_of('a') || ' / ' || pg_temp.steps_of('a') || ' / ' || pg_temp.steps_of('b');
  IF v_seen <> 'friend* challenge ticket push / friend* challenge ticket push / friend* challenge ticket push'
     OR public.total_xp(pg_temp.uid('a')) <> 20
     OR (SELECT string_agg(code || amount || (payload ->> 'title_en'), ',') FROM public.user_events
          WHERE user_id = pg_temp.uid('a') AND type = 'task_completed') <> 'first_friend20Make a friend' THEN
    RAISE EXCEPTION 'wrong credit: %', v_seen;
  END IF;

  INSERT INTO public.tickets (user_id, request_id, stake, total_odds, potential_payout, payout_max, postponed_wait_hours)
    VALUES (pg_temp.uid('a'), gen_random_uuid(), 10, 2, 20, 1000, 48);
  -- What was done stays done.
  DELETE FROM public.friends WHERE user_id = pg_temp.uid('a');
  IF pg_temp.steps_of('a') <> 'friend* challenge ticket* push' THEN
    RAISE EXCEPTION 'a finished step came back';
  END IF;

  -- The machine and the team have their own switch, and their own place in the order.
  UPDATE public.app_settings SET value = 1 WHERE key IN ('machine_enabled', 'teams_enabled');
  INSERT INTO public.machine_rounds (id, week, postponed_wait_hours)
    VALUES ('f1000000-0000-0000-0000-0000000000f1', '2001-01-01', 48);
  INSERT INTO public.machine_entries (round_id, user_id)
    VALUES ('f1000000-0000-0000-0000-0000000000f1', pg_temp.uid('a'));
  v_seen := pg_temp.steps_of('a');
  IF v_seen <> 'machine* friend* challenge team ticket* push' THEN
    RAISE EXCEPTION 'wrong steps with the machine: %', v_seen;
  END IF;
  INSERT INTO public.teams (id, name) VALUES ('f1000000-0000-0000-0000-0000000000f2', 'Steps test');
  INSERT INTO public.team_members (team_id, user_id)
    VALUES ('f1000000-0000-0000-0000-0000000000f2', pg_temp.uid('a'));
  v_seen := pg_temp.steps_of('a');
  IF v_seen <> 'machine* friend* challenge team* ticket* push' THEN
    RAISE EXCEPTION 'wrong steps with the team: %', v_seen;
  END IF;

  -- Gone when nothing is left.
  UPDATE public.app_settings SET value = 0 WHERE key = 'push_enabled';
  INSERT INTO public.xp_ledger (user_id, source, reference_id, amount)
    VALUES (pg_temp.uid('a'), 'first_step', 'challenge', 20);
  IF pg_temp.steps_of('a') <> '' THEN
    RAISE EXCEPTION 'shown after the last step';
  END IF;

  -- Hidden by the player, who still gets the XP.
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid('b')::text, true);
  SET LOCAL ROLE authenticated;
  PERFORM public.hide_first_steps(), public.hide_first_steps();
  RESET ROLE;
  IF pg_temp.steps_of('b') <> '' THEN
    RAISE EXCEPTION 'hidden steps are shown';
  END IF;

  -- An old player does not get them.
  UPDATE public.profiles SET created_at = now() - interval '31 days' WHERE id = pg_temp.uid('c');
  IF pg_temp.steps_of('c') <> '' THEN
    RAISE EXCEPTION 'shown to an old player';
  END IF;
END;
$$;

ROLLBACK;

\echo 'first steps checks: PASS'
