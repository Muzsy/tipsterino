\echo 'shop seasons checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('db000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'season_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('db000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
-- Calls a function as a player.
CREATE FUNCTION pg_temp.act(p_key text, p_call text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT to_jsonb(' || p_call || ')' INTO v_answer;
  RESET ROLE;
  PERFORM set_config('request.jwt.claim.sub', '', true);
  RETURN v_answer;
END $$;
-- An item in the shop of a player, or null.
CREATE FUNCTION pg_temp.item(p_key text, p_code text) RETURNS jsonb LANGUAGE sql AS $$
  SELECT i FROM jsonb_array_elements(pg_temp.act(p_key, 'public.get_shop()') -> 'items') i WHERE i ->> 'code' = p_code;
$$;
-- What runs at a moment in Budapest, and what comes next with its first day.
CREATE FUNCTION pg_temp.at(p_at text) RETURNS text LANGUAGE sql AS $$
  SELECT coalesce(max(code) FILTER (WHERE is_running), '-') || ' '
         || (array_agg(code || ' ' || starts_on ORDER BY starts_on) FILTER (WHERE NOT is_running))[1]
    FROM public.shop_season_days(p_at::timestamp AT TIME ZONE 'Europe/Budapest');
$$;

DO $$
DECLARE
  v_role text;
  v_today date := (now() AT TIME ZONE 'Europe/Budapest')::date;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_table_privilege(v_role, 'public.shop_seasons', 'SELECT')
       OR has_function_privilege(v_role, 'public.shop_season_days(timestamptz)', 'EXECUTE') THEN
      RAISE EXCEPTION '% has too many privileges', v_role;
    END IF;
  END LOOP;
  IF has_function_privilege('anon', 'public.get_hats(uuid[])', 'EXECUTE')
     OR has_function_privilege('anon', 'public.get_my_hats()', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon has too many privileges';
  END IF;

  -- The calendar: the first and the last day are included, and each year is the same.
  PERFORM pg_temp.expect('before the first', pg_temp.at('2026-12-31 12:00'), '- snow 2027-01-08');
  PERFORM pg_temp.expect('not yet', pg_temp.at('2027-01-07 23:59'), '- snow 2027-01-08');
  PERFORM pg_temp.expect('first day', pg_temp.at('2027-01-08 00:00'), 'snow carnival 2027-02-01');
  PERFORM pg_temp.expect('last day', pg_temp.at('2027-01-31 23:59'), 'snow carnival 2027-02-01');
  PERFORM pg_temp.expect('the next one', pg_temp.at('2027-02-01 00:00'), 'carnival finals 2027-05-10');
  PERFORM pg_temp.expect('between two', pg_temp.at('2027-03-10 12:00'), '- finals 2027-05-10');
  PERFORM pg_temp.expect('end of the year', pg_temp.at('2027-12-24 12:00'), '- snow 2028-01-08');
  PERFORM pg_temp.expect('years later', pg_temp.at('2031-10-31 12:00'), 'halloween snow 2032-01-08');
  INSERT INTO public.shop_seasons (code, starts_on, ends_on) VALUES ('new_year', '2027-12-01', '2028-01-06');
  PERFORM pg_temp.expect('before new year', pg_temp.at('2028-12-31 23:59'), 'new_year snow 2029-01-08');
  PERFORM pg_temp.expect('after new year', pg_temp.at('2029-01-06 23:59'), 'new_year snow 2029-01-08');
  PERFORM pg_temp.expect('over', pg_temp.at('2029-01-07 00:00'), '- snow 2029-01-08');
  UPDATE public.shop_seasons SET is_enabled = false WHERE code = 'new_year';
  PERFORM pg_temp.expect('switched off', pg_temp.at('2028-12-31 23:59'), '- snow 2029-01-08');

  -- Every collection has one of each, for the same price.
  IF EXISTS (
    SELECT 1 FROM public.shop_seasons s
     WHERE s.code <> 'new_year' AND 50 IS DISTINCT FROM (
       SELECT sum(price) FROM public.shop_items i WHERE i.season = s.code
       HAVING count(*) = 4 AND count(DISTINCT kind) = 4)) THEN
    RAISE EXCEPTION 'a collection is not complete';
  END IF;

  UPDATE public.app_settings SET value = 1 WHERE key IN ('shop_enabled', 'own_shirt_enabled');
  PERFORM public.admin_adjust_shop_points(pg_temp.uid('a'), 100);

  -- Out of its days nothing of it is seen or sold.
  UPDATE public.shop_seasons SET is_enabled = code = 'snow', starts_on = v_today + 1, ends_on = v_today + 9;
  PERFORM pg_temp.expect('no collection', pg_temp.act('a', 'public.get_shop()') ->> 'season', NULL);
  PERFORM pg_temp.expect('the next', pg_temp.act('a', 'public.get_shop()') -> 'next_season' ->> 'starts_on', (v_today + 1)::text);
  PERFORM pg_temp.expect('unseen', pg_temp.item('a', 'hat_bobble')::text, NULL);
  PERFORM pg_temp.expect('not sold yet', pg_temp.act('a', 'public.buy_shop_item(''hat_bobble'', 10)') ->> 'reason', 'not_found');

  -- On its last day it is.
  UPDATE public.shop_seasons SET starts_on = v_today, ends_on = v_today WHERE code = 'snow';
  PERFORM pg_temp.expect('collection', pg_temp.act('a', 'public.get_shop()') -> 'season' ->> 'ends_on', v_today::text);
  PERFORM pg_temp.expect('sold', pg_temp.item('a', 'hat_bobble')::text,
    '{"code": "hat_bobble", "kind": "hat", "price": 10, "is_new": false, "season": "snow", "can_use": true, "is_sold": true, "is_used": false, "is_owned": false}');
  PERFORM pg_temp.expect('others are not', pg_temp.item('a', 'hat_witch')::text, NULL);
  PERFORM pg_temp.expect('nor sold', pg_temp.act('a', 'public.buy_shop_item(''hat_witch'', 10)') ->> 'reason', 'not_found');
  PERFORM pg_temp.expect('bought', pg_temp.act('a', 'public.buy_shop_item(''hat_bobble'', 10)') ->> 'status', 'bought');
  PERFORM pg_temp.expect('put on at once', pg_temp.item('a', 'hat_bobble') ->> 'is_used', 'true');

  -- After that it stays with its owner, who can wear it.
  UPDATE public.shop_seasons SET starts_on = v_today - 9, ends_on = v_today - 1 WHERE code = 'snow';
  PERFORM pg_temp.expect('kept', pg_temp.item('a', 'hat_bobble') ->> 'is_owned', 'true');
  PERFORM pg_temp.expect('not sold any more', pg_temp.item('a', 'hat_bobble') ->> 'is_sold', 'false');
  PERFORM pg_temp.expect('gone for others', pg_temp.item('b', 'hat_bobble')::text, NULL);
  PERFORM pg_temp.act('a', 'public.use_shop_item(''hat'', null)');
  PERFORM pg_temp.expect('off', pg_temp.act('a', 'public.get_my_hats()')::text, '{"worn": null, "owned": ["hat_bobble"]}');
  PERFORM pg_temp.act('a', 'public.use_shop_item(''hat'', ''hat_bobble'')');
  PERFORM pg_temp.expect('on', pg_temp.act('a', 'public.get_my_hats()') ->> 'worn', 'hat_bobble');
  BEGIN
    PERFORM pg_temp.act('b', 'public.use_shop_item(''hat'', ''hat_bobble'')');
    RAISE EXCEPTION 'wears the hat of somebody else' USING errcode = 'ZZ001';
  EXCEPTION WHEN invalid_parameter_value THEN RESET ROLE;
  END;

  -- Others see it, except those who are blocked or have no shop.
  PERFORM pg_temp.expect('seen', pg_temp.act('b', format('public.get_hats(array[%L, %L]::uuid[])', pg_temp.uid('a'), pg_temp.uid('b')))::text,
    jsonb_build_object(pg_temp.uid('a'), 'hat_bobble')::text);
  INSERT INTO public.blocks (blocker_id, blocked_id) VALUES (pg_temp.uid('a'), pg_temp.uid('c'));
  PERFORM pg_temp.expect('blocked', pg_temp.act('c', format('public.get_hats(array[%L]::uuid[])', pg_temp.uid('a')))::text, '{}');
  UPDATE public.app_settings SET value = 0 WHERE key = 'shop_enabled';
  PERFORM pg_temp.expect('without a shop', pg_temp.act('b', format('public.get_hats(array[%L]::uuid[])', pg_temp.uid('a')))::text, '{}');
  PERFORM pg_temp.expect('no hats without a shop', pg_temp.act('a', 'public.get_my_hats()')::text, NULL);
  UPDATE public.app_settings SET value = 1 WHERE key = 'shop_enabled';

  -- The new ones are only new for a while.
  UPDATE public.shop_items SET new_until = v_today WHERE code = 'hat_cap';
  PERFORM pg_temp.expect('new', pg_temp.item('b', 'hat_cap') ->> 'is_new', 'true');
  UPDATE public.shop_items SET new_until = v_today - 1 WHERE code = 'hat_cap';
  PERFORM pg_temp.expect('not new', pg_temp.item('b', 'hat_cap') ->> 'is_new', 'false');

  DELETE FROM auth.users WHERE id = pg_temp.uid('a');
  IF EXISTS (SELECT 1 FROM public.shop_looks WHERE user_id = pg_temp.uid('a')) THEN
    RAISE EXCEPTION 'a deleted account left its hat';
  END IF;
END;
$$;

ROLLBACK;

\echo 'shop seasons checks passed'
