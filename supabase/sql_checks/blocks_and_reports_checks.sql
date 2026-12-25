\echo 'blocks and reports checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT id::uuid, jsonb_build_object('nickname', nickname, 'avatar_key', 'default',
                                    'consents', '["adult","terms","privacy"]'::jsonb)
  FROM (VALUES
    ('c0000000-0000-0000-0000-00000000000a', 'block_test_a'),
    ('c0000000-0000-0000-0000-00000000000b', 'block_test_b'),
    ('c0000000-0000-0000-0000-00000000000c', 'block_test_c')
  ) AS u(id, nickname);

INSERT INTO public.friends (user_id, friend_id, status) VALUES
  ('c0000000-0000-0000-0000-00000000000a', 'c0000000-0000-0000-0000-00000000000b', 'accepted'),
  ('c0000000-0000-0000-0000-00000000000b', 'c0000000-0000-0000-0000-00000000000c', 'rejected');
INSERT INTO public.messages (id, sender_id, receiver_id, content) VALUES
  ('c0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-00000000000b', 'c0000000-0000-0000-0000-00000000000a', 'rude'),
  ('c0000000-0000-0000-0000-000000000002', 'c0000000-0000-0000-0000-00000000000b', 'c0000000-0000-0000-0000-00000000000a', 'more'),
  ('c0000000-0000-0000-0000-000000000003', 'c0000000-0000-0000-0000-00000000000a', 'c0000000-0000-0000-0000-00000000000b', 'mine');

CREATE FUNCTION pg_temp.act_as(p_user uuid) RETURNS void LANGUAGE sql AS
  $$ SELECT set_config('request.jwt.claim.sub', p_user::text, true) $$;

DO $$
DECLARE
  v_a uuid := 'c0000000-0000-0000-0000-00000000000a';
  v_b uuid := 'c0000000-0000-0000-0000-00000000000b';
  v_c uuid := 'c0000000-0000-0000-0000-00000000000c';
  v_table text;
  v_role text;
  v_function regprocedure;
  v_user uuid;
  v_other uuid;
  v_answer jsonb;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    FOREACH v_table IN ARRAY ARRAY['public.blocks', 'public.reports'] LOOP
      IF has_table_privilege(v_role, v_table, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE') THEN
        RAISE EXCEPTION '% can access %', v_role, v_table;
      END IF;
    END LOOP;
  END LOOP;
  FOREACH v_function IN ARRAY ARRAY[
    'public.block_user(uuid)', 'public.unblock_user(uuid)', 'public.list_blocked_users()',
    'public.report_content(text, uuid, text, text)', 'public.unread_message_counts()'
  ]::regprocedure[] LOOP
    IF has_function_privilege('anon', v_function, 'EXECUTE') THEN
      RAISE EXCEPTION 'anon can call %', v_function;
    END IF;
  END LOOP;

  -- Reports: only a received message, once, with a valid reason.
  PERFORM pg_temp.act_as(v_a);
  SET LOCAL ROLE authenticated;
  IF (SELECT unread FROM public.unread_message_counts() WHERE sender_id = v_b) IS DISTINCT FROM 2 THEN
    RAISE EXCEPTION 'wrong unread count';
  END IF;
  v_answer := public.report_content('message', 'c0000000-0000-0000-0000-000000000001', 'offensive');
  IF v_answer <> '{"reported": true}' THEN
    RAISE EXCEPTION 'message was not reported: %', v_answer;
  END IF;
  v_answer := public.report_content('message', 'c0000000-0000-0000-0000-000000000001', 'spam');
  IF v_answer ->> 'reason' IS DISTINCT FROM 'duplicate' THEN
    RAISE EXCEPTION 'message was reported twice: %', v_answer;
  END IF;
  v_answer := public.report_content('profile', v_b, 'other', ' fake name ');
  IF v_answer <> '{"reported": true}' THEN
    RAISE EXCEPTION 'profile was not reported: %', v_answer;
  END IF;
  v_answer := public.report_content('profile', v_b, 'spam');
  IF v_answer ->> 'reason' IS DISTINCT FROM 'duplicate' THEN
    RAISE EXCEPTION 'profile was reported twice: %', v_answer;
  END IF;

  FOREACH v_table IN ARRAY ARRAY['message', 'profile', 'other_type'] LOOP
    BEGIN
      -- The own message, the own profile and an unknown type.
      PERFORM public.report_content(v_table,
        CASE v_table WHEN 'message' THEN 'c0000000-0000-0000-0000-000000000003'::uuid ELSE v_a END,
        'spam');
      RAISE EXCEPTION 'own % could be reported', v_table USING ERRCODE = 'ZZ001';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
  END LOOP;
  BEGIN
    PERFORM public.report_content('profile', v_c, 'other', '  ');
    RAISE EXCEPTION 'reason other without a note' USING ERRCODE = 'ZZ001';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  RESET ROLE;

  -- Somebody else's message cannot be reported, so it cannot be probed either.
  PERFORM pg_temp.act_as(v_c);
  SET LOCAL ROLE authenticated;
  BEGIN
    PERFORM public.report_content('message', 'c0000000-0000-0000-0000-000000000001', 'spam');
    RAISE EXCEPTION 'a foreign message was reported' USING ERRCODE = 'ZZ001';
  EXCEPTION WHEN no_data_found THEN NULL;
  END;
  RESET ROLE;

  IF (SELECT content FROM public.reports WHERE target_type = 'message') <> 'rude'
     OR (SELECT note FROM public.reports WHERE target_type = 'profile') <> 'fake name' THEN
    RAISE EXCEPTION 'the report does not hold the reported content';
  END IF;

  -- Blocking ends the friendship and hides both users from each other.
  PERFORM pg_temp.act_as(v_a);
  SET LOCAL ROLE authenticated;
  PERFORM public.block_user(v_b);
  PERFORM public.block_user(v_b);
  IF (SELECT array_agg(nickname) FROM public.list_blocked_users()) <> ARRAY['block_test_b'] THEN
    RAISE EXCEPTION 'wrong list of blocked users';
  END IF;
  RESET ROLE;

  FOR v_user, v_other IN VALUES (v_a, v_b), (v_b, v_a) LOOP
    PERFORM pg_temp.act_as(v_user);
    SET LOCAL ROLE authenticated;
    IF EXISTS (SELECT 1 FROM public.public_profiles WHERE id = v_other)
       OR (SELECT count(*) FROM public.public_profiles WHERE id IN (v_user, v_c)) <> 2 THEN
      RAISE EXCEPTION 'wrong visible profiles after blocking';
    END IF;
    IF EXISTS (SELECT 1 FROM public.friends WHERE v_other IN (user_id, friend_id)) THEN
      RAISE EXCEPTION 'the friendship survived the block';
    END IF;
    BEGIN
      INSERT INTO public.friends (user_id, friend_id, status) VALUES (v_user, v_other, 'pending');
      RAISE EXCEPTION 'a request was sent despite the block' USING ERRCODE = 'ZZ001';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
      INSERT INTO public.messages (sender_id, receiver_id, content) VALUES (v_user, v_other, 'x');
      RAISE EXCEPTION 'a message was sent despite the block' USING ERRCODE = 'ZZ001';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    RESET ROLE;
  END LOOP;

  -- The blocked user does not see the block and cannot lift it.
  PERFORM pg_temp.act_as(v_b);
  SET LOCAL ROLE authenticated;
  IF EXISTS (SELECT 1 FROM public.list_blocked_users()) THEN
    RAISE EXCEPTION 'the blocked user sees the block';
  END IF;
  PERFORM public.unblock_user(v_a);
  -- Blocking and unblocking does not clear a rejection.
  PERFORM public.block_user(v_c);
  PERFORM public.unblock_user(v_c);
  IF NOT EXISTS (SELECT 1 FROM public.friends WHERE user_id = v_b AND friend_id = v_c AND status = 'rejected') THEN
    RAISE EXCEPTION 'a rejection was cleared by blocking';
  END IF;
  RESET ROLE;
  IF NOT EXISTS (SELECT 1 FROM public.blocks WHERE blocker_id = v_a AND blocked_id = v_b) THEN
    RAISE EXCEPTION 'the blocked user lifted the block';
  END IF;

  -- After unblocking a new request is possible.
  PERFORM pg_temp.act_as(v_a);
  SET LOCAL ROLE authenticated;
  PERFORM public.unblock_user(v_b);
  INSERT INTO public.friends (user_id, friend_id, status) VALUES (v_a, v_b, 'pending');
  RESET ROLE;

  -- A report outlives the reporter and the message, not the reported user.
  DELETE FROM auth.users WHERE id = v_a;
  IF (SELECT count(*) FROM public.reports WHERE reporter_id IS NULL AND reported_user_id = v_b) <> 2 THEN
    RAISE EXCEPTION 'reports were lost with the reporter';
  END IF;
  DELETE FROM auth.users WHERE id = v_b;
  IF EXISTS (SELECT 1 FROM public.reports WHERE reported_user_id = v_b) THEN
    RAISE EXCEPTION 'reports outlived the reported user';
  END IF;
END;
$$;

ROLLBACK;

\echo 'blocks and reports checks: PASS'
