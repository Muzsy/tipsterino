\echo 'invites checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('d6000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;

CREATE FUNCTION pg_temp.register(p_key text, p_invite jsonb DEFAULT NULL, p_confirmed boolean DEFAULT true)
  RETURNS void LANGUAGE sql AS $$
  INSERT INTO auth.users (id, email_confirmed_at, raw_user_meta_data)
  VALUES (pg_temp.uid(p_key), CASE WHEN p_confirmed THEN now() END,
          jsonb_build_object('nickname', 'invite_test_' || p_key, 'avatar_key', 'default',
                             'consents', '["adult","terms","privacy"]'::jsonb)
          || CASE WHEN p_invite IS NULL THEN '{}' ELSE jsonb_build_object('invite_code', p_invite) END);
$$;

-- Null key: a guest.
CREATE FUNCTION pg_temp.run(p_key text, p_sql text, p_code text DEFAULT NULL) RETURNS text
  LANGUAGE plpgsql AS $$
DECLARE v_answer text;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', coalesce(pg_temp.uid(p_key)::text, ''), true);
  IF p_key IS NULL THEN SET LOCAL ROLE anon; ELSE SET LOCAL ROLE authenticated; END IF;
  EXECUTE 'SELECT public.' || p_sql INTO v_answer USING p_code;
  RESET ROLE;
  RETURN v_answer;
END $$;

-- The requests of a user, for example "a>b pending".
CREATE FUNCTION pg_temp.requests(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT string_agg(right(user_id::text, 1) || '>' || right(friend_id::text, 1) || ' ' || status, ', '
                    ORDER BY user_id, friend_id)
    FROM public.friends WHERE pg_temp.uid(p_key) IN (user_id, friend_id);
$$;

DO $$
DECLARE
  v_role text;
  v_code text;
  v_old text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_table_privilege(v_role, 'public.invites', 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE')
       OR has_function_privilege(v_role, 'public.request_from_inviter(text, uuid)', 'EXECUTE')
       OR has_function_privilege(v_role, 'public.new_invite_code()', 'EXECUTE') THEN
      RAISE EXCEPTION '% can access the invites', v_role;
    END IF;
  END LOOP;
  IF has_function_privilege('anon', 'public.get_invite_code()', 'EXECUTE')
     OR has_function_privilege('anon', 'public.replace_invite_code()', 'EXECUTE')
     OR has_function_privilege('anon', 'public.redeem_invite(text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon can call the functions of members';
  END IF;

  PERFORM pg_temp.register('a');
  v_code := pg_temp.run('a', 'get_invite_code()');
  IF v_code !~ '^[a-z2-9]{10}$' OR pg_temp.run('a', 'get_invite_code()') <> v_code THEN
    RAISE EXCEPTION 'wrong code: %', v_code;
  END IF;

  -- The page behind the link, for guests.
  IF pg_temp.run(NULL, 'get_invite($1)', upper(v_code))::jsonb
       <> '{"kind": "friend", "nickname": "invite_test_a", "avatar_key": "default"}'
     OR pg_temp.run(NULL, 'get_invite($1)', 'aaaaaaaaaa') IS NOT NULL
     OR pg_temp.run(NULL, 'get_invite($1)') IS NOT NULL THEN
    RAISE EXCEPTION 'wrong invite page';
  END IF;

  -- The request comes with the confirmation, not before it, and only once.
  PERFORM pg_temp.register('b', to_jsonb(v_code), false);
  IF pg_temp.requests('b') IS NOT NULL THEN
    RAISE EXCEPTION 'an unconfirmed address got a request';
  END IF;
  UPDATE auth.users SET email_confirmed_at = now() WHERE id = pg_temp.uid('b');
  IF pg_temp.requests('b') IS DISTINCT FROM 'a>b pending' THEN
    RAISE EXCEPTION 'no request after the confirmation: %', pg_temp.requests('b');
  END IF;
  DELETE FROM public.friends WHERE friend_id = pg_temp.uid('b');
  UPDATE auth.users SET email_confirmed_at = now() + interval '1 second' WHERE id = pg_temp.uid('b');
  IF pg_temp.requests('b') IS NOT NULL THEN
    RAISE EXCEPTION 'a second confirmation repeated the request';
  END IF;

  -- No TippCoin or XP for an invitation.
  IF EXISTS (SELECT 1 FROM public.coins_ledger WHERE user_id IN (pg_temp.uid('a'), pg_temp.uid('b')))
     OR public.total_xp(pg_temp.uid('a')) <> 0 THEN
    RAISE EXCEPTION 'an invitation is rewarded';
  END IF;

  -- Confirmed at once. Then a replaced code and nonsense: only the request is missing.
  PERFORM pg_temp.register('c', to_jsonb(v_code));
  v_old := v_code;
  v_code := pg_temp.run('a', 'replace_invite_code()');
  PERFORM pg_temp.register('d', to_jsonb(v_old));
  PERFORM pg_temp.register('e', '{"x": [1]}');
  PERFORM pg_temp.register('f', 'null');
  IF v_code = v_old OR pg_temp.run('a', 'get_invite_code()') <> v_code
     OR pg_temp.run(NULL, 'get_invite($1)', v_old) IS NOT NULL
     OR pg_temp.requests('a') IS DISTINCT FROM 'a>c pending'
     OR (SELECT count(*) FROM public.profiles WHERE nickname LIKE 'invite\_test\__') <> 6 THEN
    RAISE EXCEPTION 'wrong end of a registration: %', pg_temp.requests('a');
  END IF;

  -- Even an unexpected failure lets the registration through.
  ALTER TABLE public.friends ADD CONSTRAINT invites_check_break CHECK (friend_id <> 'd6000000-0000-0000-0000-000000000009');
  PERFORM pg_temp.register('9', to_jsonb(v_code));
  ALTER TABLE public.friends DROP CONSTRAINT invites_check_break;
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = pg_temp.uid('9')) OR pg_temp.requests('9') IS NOT NULL THEN
    RAISE EXCEPTION 'a failing request stopped the registration';
  END IF;

  -- Members who open a link.
  IF pg_temp.run('d', 'redeem_invite($1)', v_code) <> '{"status": "requested"}'
     OR pg_temp.run('d', 'redeem_invite($1)', v_code) <> '{"status": "exists"}'
     OR pg_temp.run('a', 'redeem_invite($1)', v_code) <> '{"status": "self"}'
     OR pg_temp.run('e', 'redeem_invite($1)', v_old) <> '{"status": "invalid"}'
     OR pg_temp.requests('d') <> 'a>d pending' THEN
    RAISE EXCEPTION 'wrong answers to members';
  END IF;

  -- A block is indistinguishable from a wrong code, in both directions.
  PERFORM pg_temp.run('a', 'block_user(''' || pg_temp.uid('e') || ''')::text');
  PERFORM pg_temp.run('f', 'block_user(''' || pg_temp.uid('a') || ''')::text');
  IF pg_temp.run('e', 'redeem_invite($1)', v_code) <> '{"status": "invalid"}'
     OR pg_temp.run('f', 'redeem_invite($1)', v_code) <> '{"status": "invalid"}'
     OR pg_temp.run('e', 'get_invite($1)', v_code) IS NOT NULL
     OR pg_temp.requests('e') IS NOT NULL OR pg_temp.requests('f') IS NOT NULL THEN
    RAISE EXCEPTION 'the block does not hold for invites';
  END IF;

  -- Guessing is limited.
  FOR i IN 1..20 LOOP
    PERFORM pg_temp.run('b', 'redeem_invite($1)', 'aaaaaaaaaa');
  END LOOP;
  IF pg_temp.run('b', 'redeem_invite($1)', v_code) <> '{"status": "rate_limited"}' THEN
    RAISE EXCEPTION 'guessing codes is not limited';
  END IF;

  DELETE FROM auth.users WHERE id = pg_temp.uid('a');
  IF EXISTS (SELECT 1 FROM public.invites WHERE code = v_code) THEN
    RAISE EXCEPTION 'the code of a deleted account still works';
  END IF;
END;
$$;

ROLLBACK;

\echo 'invites checks: PASS'
