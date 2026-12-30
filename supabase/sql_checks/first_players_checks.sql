\echo 'first players checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('f5000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'first_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c', 'd', 'e']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('f5000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
-- Calls a function as a player.
CREATE FUNCTION pg_temp.act(p_key text, p_call text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v_answer text;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT (' || p_call || ')::text' INTO v_answer;
  RESET ROLE;
  PERFORM set_config('request.jwt.claim.sub', '', true);
  RETURN v_answer;
END $$;
CREATE FUNCTION pg_temp.mine(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, 'public.get_my_first_player()');
$$;
CREATE FUNCTION pg_temp.has_badge(p_viewer text, p_owner text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.act(p_viewer, format('public.is_first_player(%L)', pg_temp.uid(p_owner)));
$$;
CREATE FUNCTION pg_temp.shirt(p_viewer text, p_owner text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.act(p_viewer, format('public.get_shirts(array[%L]::uuid[]) #>> ''{%s,product}''',
                                      pg_temp.uid(p_owner), pg_temp.uid(p_owner)));
$$;
-- The tip of a player in one of the games.
CREATE FUNCTION pg_temp.tip(p_key text) RETURNS void LANGUAGE sql AS $$
  INSERT INTO public.machine_entries (round_id, user_id)
  VALUES ('f5100000-0000-0000-0000-000000000001', pg_temp.uid(p_key));
$$;

INSERT INTO public.machine_rounds (id, week, postponed_wait_hours)
VALUES ('f5100000-0000-0000-0000-000000000001', '2126-01-07', 48);

DO $$
BEGIN
  IF has_table_privilege('authenticated', 'public.first_players', 'SELECT, INSERT, UPDATE, DELETE')
     OR has_function_privilege('anon', 'public.get_my_first_player()', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.add_first_player(uuid)', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.has_tipped(uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'too many privileges';
  END IF;

  PERFORM pg_temp.expect('starts switched off', public.app_setting('first_players_enabled')::text, '0');
  PERFORM pg_temp.tip('a');
  PERFORM pg_temp.expect('nothing while off', pg_temp.mine('a'), NULL);
  UPDATE public.app_settings SET value = 1 WHERE key IN ('first_players_enabled', 'own_shirt_enabled');
  UPDATE public.app_settings SET value = 0 WHERE key = 'shop_enabled';

  -- After the first tip.
  PERFORM pg_temp.expect('not without a tip', pg_temp.mine('b'), NULL);
  PERFORM pg_temp.expect('after a tip', pg_temp.mine('a'), '{"is_new": true}');
  PERFORM pg_temp.expect('nobody sees it before a does', pg_temp.has_badge('b', 'a'), 'false');
  PERFORM pg_temp.expect('not put on by itself', pg_temp.shirt('b', 'a'), NULL);

  -- Put away, then put on, also without a shop.
  PERFORM pg_temp.act('a', 'public.open_first_player(false)');
  PERFORM pg_temp.expect('seen', pg_temp.mine('a'), '{"is_new": false}');
  PERFORM pg_temp.expect('b sees the badge of a', pg_temp.has_badge('b', 'a'), 'true');
  PERFORM pg_temp.expect('b has none', pg_temp.has_badge('a', 'b'), 'false');
  PERFORM pg_temp.expect('put away', pg_temp.shirt('b', 'a'), NULL);
  PERFORM pg_temp.act('a', 'public.open_first_player(true)');
  PERFORM pg_temp.expect('put on', pg_temp.shirt('b', 'a'), 'shirt_og');
  PERFORM pg_temp.act('a', 'public.use_shop_item(''shirt'', null)');
  PERFORM pg_temp.expect('taken off', pg_temp.shirt('b', 'a'), NULL);
  BEGIN
    PERFORM pg_temp.act('b', 'public.open_first_player(true)');
    RAISE EXCEPTION 'b put on the shirt of others';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;

  -- In the shop only its owner sees it, and nobody can buy it.
  UPDATE public.app_settings SET value = 1 WHERE key = 'shop_enabled';
  PERFORM pg_temp.expect('in the shop of a',
    pg_temp.act('a', 'public.get_shop() -> ''items'' @> ''[{"code": "shirt_og", "is_owned": true}]'''), 'true');
  PERFORM pg_temp.expect('not in the shop of b',
    pg_temp.act('b', 'public.get_shop() -> ''items'' @> ''[{"code": "shirt_og"}]'''), 'false');
  PERFORM public.admin_adjust_shop_points(pg_temp.uid('b'), 50);
  PERFORM pg_temp.expect('not sold',
    pg_temp.act('b', 'public.buy_shop_item(''shirt_og'', 1) ->> ''reason'''), 'not_found');
  BEGIN
    UPDATE public.shop_items SET is_enabled = true WHERE code = 'shirt_og';
    RAISE EXCEPTION 'it can be put on sale';
  EXCEPTION WHEN check_violation THEN NULL;
  END;

  -- The most players.
  UPDATE public.app_settings SET value = (SELECT count(*) FROM public.first_players) WHERE key = 'first_players_max';
  PERFORM pg_temp.tip('b');
  PERFORM pg_temp.expect('none left', pg_temp.mine('b'), NULL);
  UPDATE public.app_settings SET value = 1000 WHERE key = 'first_players_max';

  -- Closing it gives what is due, and takes nothing away.
  PERFORM pg_temp.tip('c');
  UPDATE public.app_settings SET value = 0 WHERE key = 'first_players_enabled';
  PERFORM pg_temp.tip('d');
  PERFORM pg_temp.expect('b tipped in time', pg_temp.mine('b'), '{"is_new": true}');
  PERFORM pg_temp.expect('c tipped in time', pg_temp.mine('c'), '{"is_new": true}');
  PERFORM pg_temp.expect('d is late', pg_temp.mine('d'), NULL);
  PERFORM pg_temp.expect('e never tipped', pg_temp.mine('e'), NULL);
  PERFORM pg_temp.expect('a keeps it', pg_temp.mine('a'), '{"is_new": false}');

  -- Only for testers.
  UPDATE public.app_settings SET value = 2 WHERE key = 'first_players_enabled';
  PERFORM pg_temp.expect('d is no tester', pg_temp.mine('d'), NULL);
  UPDATE public.app_settings SET value = 0 WHERE key = 'first_players_enabled';
  PERFORM pg_temp.expect('nor when closing', pg_temp.mine('d'), NULL);

  INSERT INTO public.blocks (blocker_id, blocked_id) VALUES (pg_temp.uid('a'), pg_temp.uid('c'));
  PERFORM pg_temp.expect('hidden from a blocked user', pg_temp.has_badge('c', 'a'), 'false');

  DELETE FROM auth.users WHERE id = pg_temp.uid('b');
  PERFORM pg_temp.expect('deleted with the account',
    (SELECT count(*)::text FROM public.first_players WHERE user_id = pg_temp.uid('b')), '0');
END;
$$;

ROLLBACK;

\echo 'first players checks: PASS'
