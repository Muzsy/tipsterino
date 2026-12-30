\echo 'shirts checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('da000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'shirt_player_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('da000000-0000-0000-0000-00000000000' || p_key)::uuid;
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
-- The number on somebody's shirt, as another player sees it.
CREATE FUNCTION pg_temp.seen(p_viewer text, p_owner text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.act(p_viewer, format('public.get_shirts(array[%L]::uuid[])', pg_temp.uid(p_owner)))
         -> pg_temp.uid(p_owner)::text ->> 'number';
$$;

CREATE FUNCTION pg_temp.shirt(p_viewer text, p_owner text) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.act(p_viewer, format('public.get_shirts(array[%L]::uuid[])', pg_temp.uid(p_owner)))
         -> pg_temp.uid(p_owner)::text;
$$;

DO $$
DECLARE
  v_save constant text := 'public.save_shirt(''sash'', ''blue'', ''yellow'', ''white'', 10)';
  v_bad text;
BEGIN
  IF has_function_privilege('anon', 'public.get_shirts(uuid[])', 'EXECUTE')
     OR has_function_privilege('anon', 'public.wear_shirt(text)', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.can_design_shirt(uuid)', 'EXECUTE')
     OR has_table_privilege('authenticated', 'public.shirts', 'SELECT') THEN
    RAISE EXCEPTION 'too many privileges';
  END IF;

  PERFORM pg_temp.expect('starts switched off', public.app_setting('own_shirt_enabled')::text, '0');
  PERFORM pg_temp.expect('no designer while off', pg_temp.act('a', 'public.get_my_shirt()')::text, NULL);
  PERFORM pg_temp.expect('no saving while off', pg_temp.act('a', v_save) #>> '{}', 'not_allowed');

  UPDATE public.app_settings SET value = 1 WHERE key = 'own_shirt_enabled';
  PERFORM pg_temp.expect('nothing yet', pg_temp.act('a', 'public.get_my_shirt()')::text, '{"worn": null, "ready": [], "shirt": null, "can_design": true}');
  PERFORM pg_temp.expect('saved', pg_temp.act('a', v_save) #>> '{}', 'saved');
  PERFORM pg_temp.expect('own shirt', pg_temp.act('a', 'public.get_my_shirt()') ->> 'shirt',
    '{"main": "blue", "number": 10, "second": "yellow", "pattern": "sash", "sleeves": "white"}');
  PERFORM pg_temp.expect('others see it', pg_temp.seen('b', 'a'), '10');
  PERFORM pg_temp.act('a', 'public.save_shirt(''rays'', ''red'', ''white'', ''red'', 7)');
  PERFORM pg_temp.expect('changed', pg_temp.seen('b', 'a'), '7');

  FOREACH v_bad IN ARRAY ARRAY[
    'public.save_shirt(''dots'', ''red'', ''white'', ''red'', 7)',
    'public.save_shirt(''rays'', ''#ff0000'', ''white'', ''red'', 7)',
    'public.save_shirt(''rays'', ''red'', ''white'', ''red'', 0)',
    'public.save_shirt(''rays'', ''red'', ''white'', ''red'', 100)',
    'public.save_shirt(''rays'', ''red'', null, ''red'', 7)'] LOOP
    BEGIN
      PERFORM pg_temp.act('a', v_bad);
    EXCEPTION WHEN check_violation OR not_null_violation THEN
      CONTINUE;
    END;
    RAISE EXCEPTION 'accepted: %', v_bad;
  END LOOP;

  -- A shirt of the shop is worn instead of the own one, with its number.
  PERFORM pg_temp.expect('not sold without a shop', pg_temp.act('a', 'public.buy_shop_item(''shirt_tiger'', 20)') ->> 'reason', 'not_found');
  UPDATE public.app_settings SET value = 1 WHERE key = 'shop_enabled';
  PERFORM public.admin_adjust_shop_points(pg_temp.uid('a'), 40);
  PERFORM public.admin_adjust_shop_points(pg_temp.uid('b'), 20);
  PERFORM pg_temp.expect('bought', pg_temp.act('a', 'public.buy_shop_item(''shirt_tiger'', 20)') ->> 'status', 'bought');
  PERFORM pg_temp.expect('worn at once', pg_temp.shirt('b', 'a')::text, '{"number": 7, "product": "shirt_tiger"}');
  PERFORM pg_temp.act('b', 'public.buy_shop_item(''shirt_ice'', 20)');
  PERFORM pg_temp.expect('without an own one', pg_temp.shirt('a', 'b')::text, '{"number": null, "product": "shirt_ice"}');
  UPDATE public.app_settings SET value = 0 WHERE key = 'shop_enabled';
  PERFORM pg_temp.expect('the own one without a shop', pg_temp.shirt('b', 'a') ->> 'pattern', 'rays');
  PERFORM pg_temp.expect('nothing without a shop', pg_temp.shirt('a', 'b')::text, NULL);
  UPDATE public.app_settings SET value = 1 WHERE key = 'shop_enabled';
  PERFORM pg_temp.act('a', 'public.use_shop_item(''shirt'', null)');
  PERFORM pg_temp.expect('taken off', pg_temp.shirt('b', 'a') ->> 'pattern', 'rays');
  PERFORM pg_temp.act('a', 'public.use_shop_item(''shirt'', ''shirt_tiger'')');
  PERFORM pg_temp.act('a', 'public.save_shirt(''rays'', ''red'', ''white'', ''red'', 7)');
  PERFORM pg_temp.expect('the new design is worn', pg_temp.shirt('b', 'a') ->> 'pattern', 'rays');
  PERFORM pg_temp.act('a', 'public.use_shop_item(''shirt'', ''shirt_tiger'')');
  -- The changing room: the design can be left off without losing it.
  PERFORM pg_temp.expect('the worn one', pg_temp.act('a', 'public.get_my_shirt()') ->> 'worn', 'shirt_tiger');
  PERFORM pg_temp.expect('the ready ones', pg_temp.act('a', 'public.get_my_shirt()') ->> 'ready', '["shirt_tiger"]');
  PERFORM pg_temp.act('a', 'public.wear_shirt(null)');
  PERFORM pg_temp.expect('no shirt', pg_temp.shirt('b', 'a')::text, NULL);
  PERFORM pg_temp.expect('none is worn', pg_temp.act('a', 'public.get_my_shirt()') ->> 'worn', NULL);
  PERFORM pg_temp.expect('the design is kept', pg_temp.act('a', 'public.get_my_shirt()') -> 'shirt' ->> 'pattern', 'rays');
  PERFORM pg_temp.act('a', 'public.wear_shirt(''own'')');
  PERFORM pg_temp.expect('the design again', pg_temp.shirt('b', 'a') ->> 'pattern', 'rays');
  PERFORM pg_temp.expect('own is worn', pg_temp.act('a', 'public.get_my_shirt()') ->> 'worn', 'own');
  PERFORM pg_temp.act('a', 'public.wear_shirt(null)');
  PERFORM pg_temp.act('a', 'public.wear_shirt(''shirt_tiger'')');
  PERFORM pg_temp.expect('a ready one', pg_temp.shirt('b', 'a')::text, '{"number": 7, "product": "shirt_tiger"}');
  -- An older app takes the ready one off like this, and expects the design.
  PERFORM pg_temp.act('a', 'public.use_shop_item(''shirt'', null)');
  PERFORM pg_temp.expect('back to the design', pg_temp.shirt('b', 'a') ->> 'pattern', 'rays');
  PERFORM pg_temp.act('a', 'public.wear_shirt(null)');
  PERFORM pg_temp.act('a', 'public.save_shirt(''rays'', ''red'', ''white'', ''red'', 7)');
  PERFORM pg_temp.expect('a saved design is worn', pg_temp.shirt('b', 'a') ->> 'pattern', 'rays');
  FOREACH v_bad IN ARRAY ARRAY['public.wear_shirt(''shirt_retro'')', 'public.wear_shirt(''nonsense'')'] LOOP
    BEGIN
      PERFORM pg_temp.act('a', v_bad);
    EXCEPTION WHEN invalid_parameter_value THEN
      CONTINUE;
    END;
    RAISE EXCEPTION 'accepted: %', v_bad;
  END LOOP;
  BEGIN
    PERFORM pg_temp.act('c', 'public.wear_shirt(''own'')');
    RAISE EXCEPTION 'wore a design that is not there';
  EXCEPTION WHEN invalid_parameter_value THEN
    NULL;
  END;
  PERFORM pg_temp.act('a', 'public.use_shop_item(''shirt'', ''shirt_tiger'')');
  UPDATE public.app_settings SET value = 0 WHERE key = 'shop_enabled';
  PERFORM pg_temp.expect('no ready one without a shop', pg_temp.act('a', 'public.get_my_shirt()') ->> 'ready', '[]');
  PERFORM pg_temp.expect('the design without a shop', pg_temp.act('a', 'public.get_my_shirt()') ->> 'worn', 'own');
  UPDATE public.app_settings SET value = 1 WHERE key = 'shop_enabled';
  UPDATE public.app_settings SET value = 0 WHERE key = 'own_shirt_enabled';
  IF pg_temp.act('a', 'public.get_shop()') -> 'items' @> '[{"kind": "shirt"}]' THEN
    RAISE EXCEPTION 'shirts are sold that nobody can see';
  END IF;
  PERFORM pg_temp.expect('not sold unseen', pg_temp.act('a', 'public.buy_shop_item(''shirt_retro'', 20)') ->> 'reason', 'not_found');
  UPDATE public.app_settings SET value = 1 WHERE key = 'own_shirt_enabled';

  INSERT INTO public.blocks (blocker_id, blocked_id) VALUES (pg_temp.uid('a'), pg_temp.uid('c'));
  PERFORM pg_temp.expect('hidden from a blocked user', pg_temp.seen('c', 'a'), NULL);

  -- Without the right to design, the shirt stays and can be taken off.
  CREATE OR REPLACE FUNCTION public.can_design_shirt(p_user_id uuid) RETURNS boolean LANGUAGE sql STABLE AS 'select false';
  PERFORM pg_temp.expect('no right, no change', pg_temp.act('a', v_save) #>> '{}', 'not_allowed');
  PERFORM pg_temp.expect('the shirt stays', pg_temp.seen('b', 'a'), '7');
  PERFORM pg_temp.act('a', 'public.remove_shirt()');
  PERFORM pg_temp.expect('taken off', pg_temp.seen('b', 'a'), NULL);
END $$;

ROLLBACK;
\echo 'shirts checks passed'
