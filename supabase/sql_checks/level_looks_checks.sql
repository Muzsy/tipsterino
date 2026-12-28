\echo 'level looks checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('5c000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
-- Runs a query as a signed-in user. The answer or the error.
CREATE FUNCTION pg_temp.run(p_key text, p_sql text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v_answer text;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT (' || p_sql || ')::text' INTO v_answer;
  RESET ROLE;
  RETURN v_answer;
EXCEPTION WHEN invalid_parameter_value OR object_not_in_prerequisite_state THEN
  RETURN SQLERRM;
END $$;
-- Brings the user to the start of a level.
CREATE FUNCTION pg_temp.reach(p_key text, p_level integer) RETURNS void LANGUAGE sql AS $$
  INSERT INTO public.xp_ledger (user_id, source, reference_id, amount)
  VALUES (pg_temp.uid(p_key), 'task', 'level ' || p_level,
          (public.xp_for_level(p_level) - public.total_xp(pg_temp.uid(p_key)))::integer);
$$;
CREATE FUNCTION pg_temp.look(p_viewer text, p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.run(p_viewer, format('public.get_looks(ARRAY[%L]::uuid[]) -> %L',
                                      pg_temp.uid(p_key), pg_temp.uid(p_key)));
$$;

INSERT INTO auth.users (id, email_confirmed_at, raw_user_meta_data)
SELECT pg_temp.uid(key), now(), jsonb_build_object(
         'nickname', 'look_test_' || key, 'avatar_key', 'default',
         'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c']) AS key;
UPDATE public.app_settings SET value = 1 WHERE key IN ('level_rewards_enabled', 'badges_enabled');

DO $$
DECLARE
  v_role text;
  v_function text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_table_privilege(v_role, 'public.profile_looks', 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE')
       OR has_table_privilege(v_role, 'public.level_rewards', 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE')
       OR has_function_privilege(v_role, 'public.worn_look(uuid, integer)', 'EXECUTE')
       OR has_function_privilege(v_role, 'public.has_level_reward(uuid, text, text)', 'EXECUTE') THEN
      RAISE EXCEPTION '% has too many privileges', v_role;
    END IF;
    FOREACH v_function IN ARRAY ARRAY['public.get_looks(uuid[])', 'public.get_level_rewards()',
                                      'public.set_look(text, text, text, text[])'] LOOP
      IF has_function_privilege(v_role, v_function, 'EXECUTE') <> (v_role = 'authenticated') THEN
        RAISE EXCEPTION 'wrong privilege of % on %', v_role, v_function;
      END IF;
    END LOOP;
  END LOOP;

  -- No level without something up to 20.
  PERFORM pg_temp.expect('empty levels', (SELECT string_agg(l::text, ',') FROM generate_series(2, 20) l
    WHERE NOT EXISTS (SELECT 1 FROM public.level_rewards r WHERE r.level = l)), NULL);
END $$;

DO $$
BEGIN
  PERFORM pg_temp.expect('nothing on the first level', pg_temp.look('b', 'a'), NULL);
  PERFORM pg_temp.reach('a', 6);
  PERFORM pg_temp.expect('told once', (SELECT string_agg(amount::text, ',') FROM public.user_events
    WHERE user_id = pg_temp.uid('a') AND type = 'level_up'), '6');
  INSERT INTO public.xp_ledger (user_id, source, reference_id, amount) VALUES (pg_temp.uid('a'), 'task', 'small', 1);
  PERFORM pg_temp.expect('not on the same level', (SELECT count(*)::text FROM public.user_events
    WHERE user_id = pg_temp.uid('a') AND type = 'level_up'), '1');
  PERFORM pg_temp.expect('the highest by itself', pg_temp.look('b', 'a'),
    '{"color": null, "frame": "starter", "level": 6, "plate": null, "stage": null, "title": "starter", "badges": []}');

  INSERT INTO public.user_badges (user_id, badge_code) VALUES
    (pg_temp.uid('a'), 'first_hit'), (pg_temp.uid('a'), 'comeback');
  PERFORM pg_temp.expect('chosen', pg_temp.run('a', $q$public.set_look('substitute', 'none', 'blue', '{first_hit}')$q$), '');
  PERFORM pg_temp.expect('worn', pg_temp.look('b', 'a'),
    '{"color": "blue", "frame": "substitute", "level": 6, "plate": null, "stage": null, "title": null, "badges": ["first_hit"]}');
  PERFORM pg_temp.expect('a later colour', pg_temp.run('a', $q$public.set_look(null, null, 'gold', '{}')$q$), 'not_reached');
  PERFORM pg_temp.expect('a later frame', pg_temp.run('a', $q$public.set_look('captain', null, null, '{}')$q$), 'not_reached');
  PERFORM pg_temp.expect('one place', pg_temp.run('a', $q$public.set_look(null, null, null, '{first_hit,comeback}')$q$), 'not_reached');
  PERFORM pg_temp.expect('a missing badge', pg_temp.run('a', $q$public.set_look(null, null, null, '{hits_100}')$q$), 'not_reached');
  PERFORM pg_temp.expect('the choices', pg_temp.run('a', $q$public.get_level_rewards() -> 'chosen' ->> 'color'$q$), 'blue');

  -- Who may see it: the same people as the level.
  UPDATE public.profile_visibility SET stats = 'friends' WHERE user_id = pg_temp.uid('a');
  INSERT INTO public.profile_visibility (user_id, stats) VALUES (pg_temp.uid('a'), 'friends') ON CONFLICT DO NOTHING;
  INSERT INTO public.friends (user_id, friend_id, status) VALUES (pg_temp.uid('a'), pg_temp.uid('b'), 'accepted');
  PERFORM pg_temp.expect('a friend', (pg_temp.look('b', 'a')::jsonb ->> 'color'), 'blue');
  PERFORM pg_temp.expect('a stranger', pg_temp.look('c', 'a'), NULL);
  PERFORM pg_temp.expect('the user', (pg_temp.look('a', 'a')::jsonb ->> 'color'), 'blue');

  -- Without an end.
  PERFORM pg_temp.run('a', $q$public.set_look(null, null, null, '{}')$q$);
  PERFORM pg_temp.reach('a', 50);
  PERFORM pg_temp.expect('the last frame', pg_temp.look('a', 'a')::jsonb ->> 'plate', NULL);
  PERFORM pg_temp.expect('its title', pg_temp.look('a', 'a')::jsonb ->> 'stage', '1');
  PERFORM pg_temp.reach('a', 73);
  PERFORM pg_temp.expect('past it', pg_temp.look('a', 'a')::jsonb ->> 'plate', '73');
  PERFORM pg_temp.expect('numbered title', pg_temp.look('a', 'a')::jsonb ->> 'stage', '3');
  INSERT INTO public.level_rewards (level, kind, code) VALUES (60, 'frame', 'later_frame'), (100, 'color', 'later_color');
  PERFORM pg_temp.expect('a frame added later', pg_temp.look('a', 'a')::jsonb ->> 'frame', 'later_frame');

  -- Reactions.
  PERFORM pg_temp.expect('a reaction of a level', public.has_level_reward(pg_temp.uid('a'), 'reaction', 'goat')::text, 'true');
  PERFORM pg_temp.expect('not reached', public.has_level_reward(pg_temp.uid('b'), 'reaction', 'goat')::text, 'false');
  PERFORM pg_temp.expect('refused', pg_temp.run('b', format('public.react_to_tip(1, %L, ''goat'')', pg_temp.uid('a'))), 'invalid_request');
  PERFORM pg_temp.expect('accepted', pg_temp.run('a', format('public.react_to_tip(1, %L, ''goat'')', pg_temp.uid('b'))), 'false');

  UPDATE public.app_settings SET value = 0 WHERE key = 'level_rewards_enabled';
  PERFORM pg_temp.expect('switched off', pg_temp.look('a', 'a'), NULL);
  PERFORM pg_temp.expect('no choices', pg_temp.run('a', 'public.get_level_rewards()'), NULL);
  PERFORM pg_temp.expect('no choosing', pg_temp.run('a', $q$public.set_look(null, null, null, '{}')$q$), 'level_rewards_disabled');
END $$;

ROLLBACK;

\echo 'level looks checks: PASS'
