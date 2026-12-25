\echo 'app settings checks starting...'

BEGIN;

SET LOCAL search_path TO pg_catalog, public, auth;

INSERT INTO auth.users (id, raw_user_meta_data)
VALUES ('a0000000-0000-0000-0000-00000000000a', '{"nickname":"settings_test","avatar_key":"default","consents":["adult","terms","privacy"]}'::jsonb);

-- ---------------------------------------------------------------------------
-- Approved starting values, as the app receives them
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_expected jsonb := '{
    "signup_bonus_amount": 500, "daily_bonus_amount": 50,
    "stake_min": 10, "stake_max": 500, "payout_max": 100000, "ticket_max_tips": 12,
    "bet_close_minutes": 2, "odds_stale_hours": 6, "postponed_wait_hours": 48,
    "leaderboard_min_tickets": 3, "forum_topics_per_day": 5, "forum_posts_per_minute": 5,
    "forum_edit_minutes": 15, "forum_hide_reports": 3
  }';
  v_actual jsonb;
BEGIN
  SET LOCAL ROLE anon;
  v_actual := public.get_app_settings();
  RESET ROLE;
  IF NOT v_actual @> v_expected THEN
    RAISE EXCEPTION 'settings: unexpected starting values: %', v_actual;
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Nobody but the database owner can change anything
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_role text;
  v_sql text;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', 'a0000000-0000-0000-0000-00000000000a', true);

  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    FOREACH v_sql IN ARRAY ARRAY[
      'UPDATE public.app_settings SET value = 1000 WHERE key = ''stake_max''',
      'INSERT INTO public.app_settings (key, value, max_value, description) VALUES (''hack'', 1, 1, ''x'')',
      'DELETE FROM public.app_settings',
      'INSERT INTO public.app_settings_log (source_table, setting, field, changed_by) VALUES (''x'', ''x'', ''x'', ''x'')',
      'DELETE FROM public.app_settings_log'
    ] LOOP
      BEGIN
        EXECUTE format('SET LOCAL ROLE %I', v_role);
        EXECUTE v_sql;
        RAISE EXCEPTION 'settings: % can run: %', v_role, v_sql;
      EXCEPTION WHEN insufficient_privilege THEN NULL;
      END;
      RESET ROLE;
    END LOOP;
  END LOOP;

  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    IF has_table_privilege(v_role, 'public.app_settings_log', 'SELECT') THEN
      RAISE EXCEPTION 'settings: % can read the change log', v_role;
    END IF;
    IF has_function_privilege(v_role, 'public.app_setting(text)', 'EXECUTE') THEN
      RAISE EXCEPTION 'settings: % can call app_setting()', v_role;
    END IF;
  END LOOP;

  PERFORM set_config('request.jwt.claim.sub', '', true);
END;
$$;

-- ---------------------------------------------------------------------------
-- Changes: validation, effect and log
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_sql text;
  v_log public.app_settings_log;
  v_last_log bigint;
BEGIN
  FOREACH v_sql IN ARRAY ARRAY[
    'UPDATE public.app_settings SET value = -1 WHERE key = ''stake_min''',
    'UPDATE public.app_settings SET value = 0 WHERE key = ''stake_min''',
    'UPDATE public.app_settings SET value = 501 WHERE key = ''stake_min''',
    'UPDATE public.app_settings SET value = 9 WHERE key = ''stake_max''',
    'UPDATE public.app_settings SET value = 499 WHERE key = ''payout_max''',
    'UPDATE public.reward_definitions SET amount = -1 WHERE code = ''signup_bonus'''
  ] LOOP
    BEGIN
      EXECUTE v_sql;
      RAISE EXCEPTION 'settings: invalid value accepted: %', v_sql;
    EXCEPTION WHEN check_violation THEN NULL;
    END;
  END LOOP;

  SELECT coalesce(max(id), 0) INTO v_last_log FROM public.app_settings_log;

  UPDATE public.app_settings SET value = 750 WHERE key = 'stake_max';
  IF public.app_setting('stake_max') <> 750
     OR (public.get_app_settings() ->> 'stake_max')::int <> 750 THEN
    RAISE EXCEPTION 'settings: the new stake_max is not visible';
  END IF;

  SELECT * INTO STRICT v_log FROM public.app_settings_log WHERE id > v_last_log;
  IF (v_log.setting, v_log.field, v_log.old_value, v_log.new_value, v_log.changed_by)
     IS DISTINCT FROM ('stake_max'::text, 'value'::text, '500'::text, '750'::text, session_user::text) THEN
    RAISE EXCEPTION 'settings: wrong log row: %', v_log;
  END IF;

  -- Related values can move together in one statement.
  UPDATE public.app_settings
     SET value = CASE key WHEN 'stake_min' THEN 2000 ELSE 3000 END
   WHERE key IN ('stake_min', 'stake_max');

  v_last_log := (SELECT max(id) FROM public.app_settings_log);
  UPDATE public.reward_definitions SET amount = 600 WHERE code = 'signup_bonus';
  SELECT * INTO STRICT v_log FROM public.app_settings_log WHERE id > v_last_log;
  IF (v_log.setting, v_log.field, v_log.old_value, v_log.new_value)
     IS DISTINCT FROM ('signup_bonus'::text, 'amount'::text, '500'::text, '600'::text) THEN
    RAISE EXCEPTION 'settings: bonus change logged wrong: %', v_log;
  END IF;

  UPDATE public.reward_definitions SET enabled = false WHERE code = 'daily_bonus';
  IF (public.get_app_settings() ->> 'daily_bonus_amount')::int <> 0 THEN
    RAISE EXCEPTION 'settings: a disabled bonus must be shown as 0';
  END IF;

  BEGIN
    UPDATE public.app_settings_log SET new_value = 'x';
    RAISE EXCEPTION 'settings: the change log can be rewritten';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    PERFORM public.app_setting('no_such_setting');
    RAISE EXCEPTION 'settings: a missing setting must raise';
  EXCEPTION WHEN no_data_found THEN NULL;
  END;
END;
$$;

ROLLBACK;

\echo 'app settings checks: PASS'
