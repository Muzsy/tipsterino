\echo 'profile and statistics checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT id::uuid, jsonb_build_object('nickname', nickname, 'avatar_key', 'default',
                                    'consents', '["adult","terms","privacy"]'::jsonb)
  FROM (VALUES
    ('d0000000-0000-0000-0000-00000000000a', 'stats_test_owner'),
    ('d0000000-0000-0000-0000-00000000000b', 'stats_test_friend'),
    ('d0000000-0000-0000-0000-00000000000c', 'stats_test_other')
  ) AS u(id, nickname);
INSERT INTO public.friends (user_id, friend_id, status) VALUES
  ('d0000000-0000-0000-0000-00000000000b', 'd0000000-0000-0000-0000-00000000000a', 'accepted'),
  ('d0000000-0000-0000-0000-00000000000c', 'd0000000-0000-0000-0000-00000000000a', 'rejected');

-- From the oldest: won 300, lost, won 150, refunded, won 120, and one open.
INSERT INTO public.tickets
  (user_id, request_id, stake, total_odds, potential_payout, payout_max,
   postponed_wait_hours, status, payout, settled_at)
SELECT 'd0000000-0000-0000-0000-00000000000a', gen_random_uuid(), 100, 2, 200, 10000, 48,
       status, payout, now() - age
  FROM (VALUES
    ('won', 300, interval '5 days'),
    ('lost', 0, interval '4 days'),
    ('won', 150, interval '3 days'),
    ('refunded', 100, interval '2 days'),
    ('won', 120, interval '1 day'),
    ('open', NULL, NULL)
  ) AS t(status, payout, age);

CREATE FUNCTION pg_temp.profile_as(p_viewer uuid, p_user uuid) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', p_viewer::text, true);
  SET LOCAL ROLE authenticated;
  v_answer := public.get_profile(p_user);
  RESET ROLE;
  RETURN v_answer;
END $$;

DO $$
DECLARE
  v_owner uuid := 'd0000000-0000-0000-0000-00000000000a';
  v_friend uuid := 'd0000000-0000-0000-0000-00000000000b';
  v_other uuid := 'd0000000-0000-0000-0000-00000000000c';
  v_stats jsonb := '{"settled": 5, "won": 3, "lost": 1, "net": 170, "biggest_win": 300, "streak": 2}';
  v_answer jsonb;
  v_role text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_table_privilege(v_role, 'public.profile_visibility', 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE') THEN
      RAISE EXCEPTION '% can access profile_visibility', v_role;
    END IF;
    IF has_function_privilege(v_role, 'public.ticket_stats(uuid)', 'EXECUTE') THEN
      RAISE EXCEPTION '% can read the statistics of anyone', v_role;
    END IF;
  END LOOP;
  IF has_function_privilege('anon', 'public.get_profile(uuid)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.set_private_profile(boolean)', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon can call the profile functions';
  END IF;

  v_answer := pg_temp.profile_as(v_owner, NULL);
  IF v_answer -> 'stats' <> v_stats OR v_answer ->> 'relation' <> 'self'
     OR v_answer ->> 'nickname' <> 'stats_test_owner' OR (v_answer ->> 'is_private')::boolean THEN
    RAISE EXCEPTION 'wrong own profile: %', v_answer;
  END IF;

  v_answer := pg_temp.profile_as(v_other, v_owner);
  IF v_answer -> 'stats' <> v_stats OR v_answer ->> 'relation' <> 'request_sent' THEN
    RAISE EXCEPTION 'wrong public profile, or the rejection is visible: %', v_answer;
  END IF;
  IF pg_temp.profile_as(v_owner, v_other) ->> 'relation' <> 'none' THEN
    RAISE EXCEPTION 'the user who rejected cannot ask';
  END IF;

  -- Private: friends still see the statistics, others do not.
  PERFORM set_config('request.jwt.claim.sub', v_owner::text, true);
  SET LOCAL ROLE authenticated;
  PERFORM public.set_private_profile(true);
  RESET ROLE;
  IF pg_temp.profile_as(v_friend, v_owner) -> 'stats' <> v_stats THEN
    RAISE EXCEPTION 'a friend lost the statistics';
  END IF;
  v_answer := pg_temp.profile_as(v_other, v_owner);
  IF v_answer -> 'stats' <> 'null' OR NOT (v_answer ->> 'is_private')::boolean THEN
    RAISE EXCEPTION 'a private profile leaks: %', v_answer;
  END IF;
  IF pg_temp.profile_as(v_owner, NULL) -> 'stats' <> v_stats THEN
    RAISE EXCEPTION 'the owner lost the statistics';
  END IF;
  -- The switch does not touch the other kinds of data.
  IF NOT EXISTS (SELECT 1 FROM public.profile_visibility WHERE user_id = v_owner
                  AND rank = 'friends' AND friends = 'only_me' AND balance = 'only_me' AND tickets = 'only_me') THEN
    RAISE EXCEPTION 'wrong visibility row';
  END IF;

  PERFORM set_config('request.jwt.claim.sub', v_owner::text, true);
  SET LOCAL ROLE authenticated;
  PERFORM public.set_private_profile(false);
  PERFORM public.block_user(v_other);
  RESET ROLE;
  IF pg_temp.profile_as(v_friend, v_owner) ->> 'is_private' <> 'false' THEN
    RAISE EXCEPTION 'the profile stayed private';
  END IF;
  IF pg_temp.profile_as(v_other, v_owner) IS NOT NULL
     OR pg_temp.profile_as(v_owner, v_other) IS NOT NULL
     OR pg_temp.profile_as(v_owner, gen_random_uuid()) IS NOT NULL THEN
    RAISE EXCEPTION 'a blocked or missing profile is visible';
  END IF;

  -- Without settled tickets every number is zero.
  IF pg_temp.profile_as(v_friend, NULL) -> 'stats'
     <> '{"settled": 0, "won": 0, "lost": 0, "net": 0, "biggest_win": 0, "streak": 0}' THEN
    RAISE EXCEPTION 'wrong empty statistics';
  END IF;
END;
$$;

ROLLBACK;

\echo 'profile and statistics checks: PASS'
