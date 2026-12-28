\echo 'visit stats checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('5b000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
CREATE FUNCTION pg_temp.act_as(p_key text) RETURNS void LANGUAGE sql AS $$
  SELECT set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
$$;

DELETE FROM public.visit_days;
UPDATE public.profiles SET created_at = now() - interval '1 year';
INSERT INTO auth.users (id, email_confirmed_at, raw_user_meta_data)
SELECT pg_temp.uid(key), now(), jsonb_build_object(
         'nickname', 'visit_test_' || key, 'avatar_key', 'default',
         'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c', 'd']) AS key;
INSERT INTO public.staff (user_id, role) VALUES (pg_temp.uid('a'), 'admin'), (pg_temp.uid('d'), 'moderator');

DO $$
DECLARE
  v_role text;
  v_today date := public.game_day(now());
  v_stats jsonb;
  v_week jsonb;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_table_privilege(v_role, 'public.visit_days', 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE')
       OR has_function_privilege(v_role, 'public.delete_old_visits()', 'EXECUTE')
       OR has_function_privilege(v_role, 'public.record_visit()', 'EXECUTE') <> (v_role = 'authenticated')
       OR has_function_privilege(v_role, 'public.staff_visit_stats()', 'EXECUTE') <> (v_role = 'authenticated') THEN
      RAISE EXCEPTION 'wrong privilege of %', v_role;
    END IF;
  END LOOP;

  UPDATE public.app_settings SET value = 0 WHERE key = 'visit_stats_enabled';
  PERFORM pg_temp.act_as('b');
  PERFORM public.record_visit();
  PERFORM pg_temp.expect('nothing while off', (SELECT count(*)::text FROM public.visit_days), '0');
  UPDATE public.app_settings SET value = 1 WHERE key = 'visit_stats_enabled';
  PERFORM public.record_visit();
  PERFORM public.record_visit();
  PERFORM pg_temp.expect('one row a day', (SELECT string_agg(day::text, ',') FROM public.visit_days), v_today::text);

  INSERT INTO public.visit_days VALUES (pg_temp.uid('c'), v_today - 101), (pg_temp.uid('c'), v_today - 100);
  PERFORM public.delete_old_visits();
  PERFORM pg_temp.expect('old ones', (SELECT count(*)::text FROM public.visit_days WHERE user_id = pg_temp.uid('c')), '1');

  -- b and c registered 20 days ago. b came back the next day and today, c a week later.
  UPDATE public.profiles SET created_at = now() - interval '20 days' WHERE id IN (pg_temp.uid('b'), pg_temp.uid('c'));
  INSERT INTO public.visit_days VALUES (pg_temp.uid('b'), v_today - 20), (pg_temp.uid('b'), v_today - 19),
    (pg_temp.uid('c'), v_today - 20), (pg_temp.uid('c'), v_today - 11);
  PERFORM pg_temp.act_as('a');
  v_stats := public.staff_visit_stats();
  PERFORM pg_temp.expect('active', v_stats ->> 'active', '1');
  SELECT w INTO v_week FROM jsonb_array_elements(v_stats -> 'weeks') w
   WHERE (w ->> 'week')::date = date_trunc('week', v_today - 20)::date;
  PERFORM pg_temp.expect('returns', (v_week - 'week')::text,
    '{"day": {"players": 2, "returned": 1}, "registered": 2, "week_after": {"players": 2, "returned": 1}}');
  PERFORM pg_temp.expect('games', jsonb_array_length(v_stats -> 'games')::text, '5');

  -- Registered before the visits were collected: unknown, not lost.
  DELETE FROM public.visit_days WHERE day < v_today - 19;
  SELECT w INTO v_week FROM jsonb_array_elements(public.staff_visit_stats() -> 'weeks') w
   WHERE (w ->> 'week')::date = date_trunc('week', v_today - 20)::date;
  PERFORM pg_temp.expect('unknown', (v_week - 'week')::text, '{"registered": 2}');

  PERFORM pg_temp.act_as('d');
  BEGIN
    PERFORM public.staff_visit_stats();
    RAISE EXCEPTION 'a moderator sees the statistics';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END $$;

ROLLBACK;

\echo 'visit stats checks: PASS'
