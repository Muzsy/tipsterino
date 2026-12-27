\echo 'player search checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('5e000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
CREATE FUNCTION pg_temp.act_as(p_key text) RETURNS void LANGUAGE sql AS $$
  SELECT set_config('request.jwt.claim.sub', coalesce(pg_temp.uid(p_key)::text, ''), true);
$$;
-- The names found by a signed-in user, in order.
CREATE FUNCTION pg_temp.search(p_key text, p_search text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v_names text;
BEGIN
  PERFORM pg_temp.act_as(p_key);
  SET LOCAL ROLE authenticated;
  SELECT string_agg(nickname, ', ') INTO v_names FROM public.search_players(p_search);
  RESET ROLE;
  RETURN v_names;
END $$;
-- The names given for the ids of a, b and c.
CREATE FUNCTION pg_temp.profiles(p_key text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v_names text;
BEGIN
  PERFORM pg_temp.act_as(p_key);
  SET LOCAL ROLE authenticated;
  SELECT string_agg(nickname, ', ' ORDER BY nickname) INTO v_names
    FROM public.get_public_profiles(ARRAY[pg_temp.uid('a'), pg_temp.uid('b'), pg_temp.uid('c')]);
  RESET ROLE;
  RETURN v_names;
END $$;

INSERT INTO auth.users (id, email_confirmed_at, raw_user_meta_data)
SELECT pg_temp.uid(key), now(), jsonb_build_object(
         'nickname', nickname, 'avatar_key', 'owl',
         'consents', '["adult","terms","privacy"]'::jsonb)
  FROM (VALUES ('a', 'zq_anna'), ('b', 'zq_bela'), ('c', 'my_zq_bela'), ('d', 'zq_belak')) AS u (key, nickname);
-- More than one answer can hold.
INSERT INTO auth.users (id, email_confirmed_at, raw_user_meta_data)
SELECT gen_random_uuid(), now(), jsonb_build_object(
         'nickname', 'zqmany_' || n, 'avatar_key', 'owl',
         'consents', '["adult","terms","privacy"]'::jsonb)
  FROM generate_series(1, 25) AS n;

DO $$
DECLARE v_role text;
BEGIN
  -- Nobody can read the whole list, only the functions.
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    IF has_table_privilege(v_role, 'public.public_profiles', 'SELECT, INSERT, UPDATE, DELETE') THEN
      RAISE EXCEPTION '% can reach public_profiles', v_role;
    END IF;
    IF has_function_privilege(v_role, 'public.count_player_search(uuid)', 'EXECUTE') THEN
      RAISE EXCEPTION '% can call count_player_search', v_role;
    END IF;
  END LOOP;
  IF has_function_privilege('anon', 'public.search_players(text)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.get_public_profiles(uuid[])', 'EXECUTE') THEN
    RAISE EXCEPTION 'guests can search';
  END IF;

  -- A new user without any friend finds everybody, the best match first.
  PERFORM pg_temp.expect('order', pg_temp.search('a', ' ZQ_Bela '), 'zq_bela, zq_belak, my_zq_bela');
  PERFORM pg_temp.expect('not oneself', pg_temp.search('a', 'zq_anna'), NULL);
  PERFORM pg_temp.expect('no wildcards', pg_temp.search('a', 'zq%bela'), NULL);
  PERFORM pg_temp.expect('one character', pg_temp.search('a', 'z'), NULL);
  PERFORM pg_temp.expect('nothing', pg_temp.search('a', NULL), NULL);
  PERFORM pg_temp.expect('at most 20',
    array_length(string_to_array(pg_temp.search('a', 'zqmany'), ', '), 1)::text, '20');

  -- A private profile hides its results, not its name.
  PERFORM pg_temp.act_as('d');
  PERFORM public.set_private_profile(true);
  PERFORM pg_temp.expect('private profile', pg_temp.search('a', 'zq_belak'), 'zq_belak');

  -- Blocked pairs do not find each other.
  PERFORM pg_temp.expect('profiles', pg_temp.profiles('a'), 'my_zq_bela, zq_anna, zq_bela');
  INSERT INTO public.blocks (blocker_id, blocked_id) VALUES (pg_temp.uid('b'), pg_temp.uid('a'));
  PERFORM pg_temp.expect('blocked by', pg_temp.search('a', 'zq_bela'), 'zq_belak, my_zq_bela');
  PERFORM pg_temp.expect('blocker', pg_temp.search('b', 'zq_anna'), NULL);
  PERFORM pg_temp.expect('profiles of blocked', pg_temp.profiles('a'), 'my_zq_bela, zq_anna');

  -- Collecting the names one search at a time is cut off.
  UPDATE public.rpc_rate_limit_state SET attempt_count = 200
   WHERE user_id = pg_temp.uid('a') AND rpc_code = 'player_search';
  BEGIN
    PERFORM pg_temp.search('a', 'zq_bela');
    RAISE EXCEPTION 'too many searches were answered' USING ERRCODE = 'ZZ001';
  EXCEPTION WHEN raise_exception THEN
    PERFORM pg_temp.expect('limit', SQLERRM, 'rate_limited');
  END;
  RESET ROLE;
  PERFORM pg_temp.expect('others can go on', pg_temp.search('c', 'zq_anna'), 'zq_anna');
END;
$$;

ROLLBACK;

\echo 'player search checks passed'
