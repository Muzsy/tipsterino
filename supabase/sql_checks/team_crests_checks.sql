\echo 'team crests checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('db000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'crest_' || key, 'avatar_key', 'default',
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
-- owned, used, can use
CREATE FUNCTION pg_temp.item(p_key text, p_code text) RETURNS text LANGUAGE sql AS $$
  SELECT (i ->> 'is_owned') || ' ' || (i ->> 'is_used') || ' ' || (i ->> 'can_use')
    FROM jsonb_array_elements(pg_temp.act(p_key, 'public.get_shop()') -> 'items') i
   WHERE i ->> 'code' = p_code;
$$;
CREATE FUNCTION pg_temp.buy(p_key text, p_code text) RETURNS text LANGUAGE sql AS $$
  SELECT coalesce(a ->> 'reason', a ->> 'balance')
    FROM pg_temp.act(p_key, format('public.buy_shop_item(%L, 15)', p_code)) a;
$$;
CREATE FUNCTION pg_temp.crest(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.act(p_key, 'public.get_team()') ->> 'crest';
$$;

UPDATE public.app_settings SET value = 1 WHERE key IN ('shop_enabled', 'teams_enabled');

DO $$
DECLARE
  v_role text;
  v_team uuid;
  v_second uuid;
  v_match public.team_matches;
  v_round uuid;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_table_privilege(v_role, 'public.team_items', 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE')
       OR has_function_privilege(v_role, 'public.shop_team(uuid)', 'EXECUTE') THEN
      RAISE EXCEPTION '% can access the crests', v_role;
    END IF;
  END LOOP;

  INSERT INTO public.teams (name) VALUES ('Crest team') RETURNING id INTO v_team;
  INSERT INTO public.teams (name) VALUES ('Other team') RETURNING id INTO v_second;
  INSERT INTO public.team_members (team_id, user_id, is_captain)
  VALUES (v_team, pg_temp.uid('a'), true), (v_team, pg_temp.uid('b'), false);
  PERFORM public.admin_adjust_shop_points(pg_temp.uid(key), 50, 'test') FROM unnest(ARRAY['a', 'b', 'c']) key;

  -- Without a team there are no crests.
  PERFORM pg_temp.expect('no team', pg_temp.item('c', 'crest_fire'), NULL);
  PERFORM pg_temp.expect('no team, buying', pg_temp.buy('c', 'crest_fire'), 'not_found');

  -- The first one goes up at once, whoever bought it; the captain decides later.
  PERFORM pg_temp.expect('plain', pg_temp.crest('a'), NULL);
  PERFORM pg_temp.expect('a member buys', pg_temp.buy('b', 'crest_fire'), '35');
  PERFORM pg_temp.expect('it is up', pg_temp.crest('a'), 'crest_fire');
  PERFORM pg_temp.expect('the captain has it', pg_temp.item('a', 'crest_fire'), 'true true true');
  PERFORM pg_temp.expect('the member has it', pg_temp.item('b', 'crest_fire'), 'true true false');
  PERFORM pg_temp.expect('nobody pays again', pg_temp.buy('a', 'crest_fire'), '50');
  PERFORM pg_temp.expect('a second one', pg_temp.buy('b', 'crest_bolt'), '20');
  PERFORM pg_temp.expect('stays with the captain''s choice', pg_temp.crest('b'), 'crest_fire');
  PERFORM pg_temp.act('a', 'public.use_shop_item(''team_crest'', ''crest_bolt'')');
  PERFORM pg_temp.expect('changed', pg_temp.crest('b'), 'crest_bolt');
  PERFORM pg_temp.expect('the captain buys', pg_temp.buy('a', 'crest_paw'), '35');
  PERFORM pg_temp.expect('the captain''s is up', pg_temp.crest('b'), 'crest_paw');
  FOREACH v_role IN ARRAY ARRAY['a', 'b'] LOOP
    BEGIN
      PERFORM pg_temp.act(v_role, format('public.use_shop_item(''team_crest'', %L)',
        CASE v_role WHEN 'a' THEN 'crest_rocket' ELSE 'crest_fire' END));
      RAISE EXCEPTION '% can change the crest', v_role USING errcode = 'ZZ001';
    EXCEPTION WHEN invalid_parameter_value THEN RESET ROLE;
    END;
  END LOOP;

  -- The opponent sees it.
  INSERT INTO public.team_rounds (week, postponed_wait_hours) VALUES ('2030-01-07', 48) RETURNING id INTO v_round;
  INSERT INTO public.team_matches (round_id) VALUES (v_round) RETURNING * INTO v_match;
  INSERT INTO public.team_match_sides (match_id, side, round_id, team_id)
  VALUES (v_match.id, 1, v_round, v_team), (v_match.id, 2, v_round, v_second);
  PERFORM pg_temp.expect('opponent', public.team_match_result(v_match, v_second) ->> 'opponent_crest', 'crest_paw');

  -- The same crest for a second team is paid again.
  UPDATE public.team_members SET left_at = now(), is_captain = false WHERE user_id = pg_temp.uid('b');
  INSERT INTO public.team_members (team_id, user_id, is_captain) VALUES (v_second, pg_temp.uid('b'), true);
  PERFORM pg_temp.expect('not theirs', pg_temp.item('b', 'crest_fire'), 'false false true');
  PERFORM pg_temp.expect('second team', pg_temp.buy('b', 'crest_fire'), '5');

  -- The crest stays when the buyer deletes the account.
  DELETE FROM auth.users WHERE id = pg_temp.uid('b');
  PERFORM pg_temp.expect('buyer is gone', pg_temp.item('a', 'crest_fire'), 'true false true');
  PERFORM pg_temp.act('a', 'public.use_shop_item(''team_crest'', null)');
  PERFORM pg_temp.expect('plain again', pg_temp.crest('a'), NULL);
END;
$$;

ROLLBACK;

\echo 'team crests checks passed'
