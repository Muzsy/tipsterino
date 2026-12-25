\echo 'account deletion checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, email_confirmed_at, encrypted_password, raw_user_meta_data)
SELECT id::uuid, now(), extensions.crypt('ValidP@ss1', extensions.gen_salt('bf', 4)),
       jsonb_build_object('nickname', nickname, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM (VALUES
    ('b0000000-0000-0000-0000-00000000000a', 'delete_test_a'),
    ('b0000000-0000-0000-0000-00000000000b', 'delete_test_b')
  ) AS u(id, nickname);

INSERT INTO public.leagues (id, name) VALUES (-71, 'Deletion check');
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
  VALUES (-71, -71, 2026, now() + interval '1 day', 'NS', 'A', 'B');
INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at)
  VALUES (-71, 7, 2, 3, 4, now());
INSERT INTO public.friends (user_id, friend_id, status) VALUES
  ('b0000000-0000-0000-0000-00000000000a', 'b0000000-0000-0000-0000-00000000000b', 'accepted');
INSERT INTO public.messages (sender_id, receiver_id, content) VALUES
  ('b0000000-0000-0000-0000-00000000000a', 'b0000000-0000-0000-0000-00000000000b', 'from a'),
  ('b0000000-0000-0000-0000-00000000000b', 'b0000000-0000-0000-0000-00000000000a', 'from b');

DO $$
DECLARE
  v_a uuid := 'b0000000-0000-0000-0000-00000000000a';
  v_b uuid := 'b0000000-0000-0000-0000-00000000000b';
  v_answer jsonb;
  v_table regclass;
  v_column name;
  v_count integer;
BEGIN
  IF has_function_privilege('anon', 'public.delete_own_account(text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon can call delete_own_account';
  END IF;

  PERFORM set_config('request.jwt.claim.sub', v_a::text, true);
  SET LOCAL ROLE authenticated;
  PERFORM public.grant_signup_bonus_if_eligible();
  v_answer := public.submit_ticket(gen_random_uuid(), 10,
    '[{"fixture_id": -71, "outcome": "home", "odds": 2}]');
  IF v_answer ->> 'status' <> 'accepted' THEN
    RAISE EXCEPTION 'setup: ticket refused: %', v_answer;
  END IF;

  -- Wrong passwords delete nothing, and the attempts are limited.
  FOR i IN 1..5 LOOP
    v_answer := public.delete_own_account(CASE i WHEN 1 THEN NULL WHEN 2 THEN '' ELSE 'wrong' END);
    IF v_answer <> '{"deleted": false, "reason": "wrong_password"}' THEN
      RAISE EXCEPTION 'attempt %: unexpected answer %', i, v_answer;
    END IF;
  END LOOP;
  v_answer := public.delete_own_account('ValidP@ss1');
  IF v_answer ->> 'reason' IS DISTINCT FROM 'rate_limited' THEN
    RAISE EXCEPTION 'attempts are not limited: %', v_answer;
  END IF;

  RESET ROLE;
  DELETE FROM public.rpc_rate_limit_state WHERE user_id = v_a;
  SET LOCAL ROLE authenticated;
  v_answer := public.delete_own_account('ValidP@ss1');
  IF v_answer <> '{"deleted": true}' THEN
    RAISE EXCEPTION 'the account was not deleted: %', v_answer;
  END IF;
  RESET ROLE;

  -- Nothing may keep the deleted user, whatever tables are added later.
  FOR v_table, v_column IN
    SELECT c.conrelid::regclass, a.attname
      FROM pg_constraint c
      JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = c.conkey[1]
     WHERE c.contype = 'f'
       AND c.connamespace = 'public'::regnamespace
       AND c.confrelid IN ('auth.users'::regclass, 'public.profiles'::regclass)
  LOOP
    EXECUTE format('SELECT count(*) FROM %s WHERE %I = $1', v_table, v_column)
      INTO v_count USING v_a;
    IF v_count <> 0 THEN
      RAISE EXCEPTION '%.% still refers to the deleted user', v_table, v_column;
    END IF;
  END LOOP;

  IF EXISTS (SELECT 1 FROM public.ticket_tips WHERE fixture_id = -71)
     OR EXISTS (SELECT 1 FROM public.messages WHERE v_b IN (sender_id, receiver_id)) THEN
    RAISE EXCEPTION 'tickets or messages were left behind';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_b) THEN
    RAISE EXCEPTION 'another account was deleted too';
  END IF;
  IF NOT public.check_nickname_available('delete_test_a') THEN
    RAISE EXCEPTION 'the nickname is not free again';
  END IF;

  -- A token that outlives the account cannot do anything.
  SET LOCAL ROLE authenticated;
  BEGIN
    PERFORM public.delete_own_account('ValidP@ss1');
    RAISE EXCEPTION 'a deleted user can still call the function' USING ERRCODE = 'ZZ001';
  EXCEPTION WHEN foreign_key_violation THEN NULL;
  END;
  RESET ROLE;
END;
$$;

SET CONSTRAINTS ALL IMMEDIATE;

ROLLBACK;

\echo 'account deletion checks: PASS'
