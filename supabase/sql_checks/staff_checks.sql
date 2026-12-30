\echo 'staff checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, email, email_confirmed_at, raw_user_meta_data)
SELECT id::uuid, nickname || '@example.com', now(),
       jsonb_build_object('nickname', nickname, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM (VALUES
    ('5a000000-0000-0000-0000-00000000000a', 'staff_admin'),
    ('5a000000-0000-0000-0000-00000000000b', 'staff_moderator'),
    ('5a000000-0000-0000-0000-00000000000c', 'staff_player_c'),
    ('5a000000-0000-0000-0000-00000000000d', 'staff_player_d'),
    ('5a000000-0000-0000-0000-00000000000e', 'staff_player_e')
  ) AS u(id, nickname);
INSERT INTO public.staff (user_id, role) VALUES
  ('5a000000-0000-0000-0000-00000000000a', 'admin');

UPDATE public.app_settings SET value = 1 WHERE key = 'teams_enabled';

INSERT INTO public.friends (user_id, friend_id, status) VALUES
  ('5a000000-0000-0000-0000-00000000000c', '5a000000-0000-0000-0000-00000000000d', 'accepted');
INSERT INTO public.messages (id, sender_id, receiver_id, content) VALUES
  ('5a000000-0000-0000-0000-000000000001', '5a000000-0000-0000-0000-00000000000c',
   '5a000000-0000-0000-0000-00000000000d', 'rude');
INSERT INTO public.teams (id, name) VALUES ('5a000000-0000-0000-0000-000000000011', 'Bad name');
INSERT INTO public.team_members (team_id, user_id, is_captain) VALUES
  ('5a000000-0000-0000-0000-000000000011', '5a000000-0000-0000-0000-00000000000c', true);

INSERT INTO public.reports (id, reporter_id, reported_user_id, target_type, message_id, content, reason, note) VALUES
  ('5a000000-0000-0000-0000-000000000021', '5a000000-0000-0000-0000-00000000000d',
   '5a000000-0000-0000-0000-00000000000c', 'message', '5a000000-0000-0000-0000-000000000001', 'rude', 'offensive', null),
  ('5a000000-0000-0000-0000-000000000022', '5a000000-0000-0000-0000-00000000000d',
   '5a000000-0000-0000-0000-00000000000c', 'profile', null, 'staff_player_c', 'spam', null),
  ('5a000000-0000-0000-0000-000000000023', '5a000000-0000-0000-0000-00000000000e',
   '5a000000-0000-0000-0000-00000000000c', 'profile', null, 'staff_player_c', 'other', 'fake'),
  ('5a000000-0000-0000-0000-000000000024', '5a000000-0000-0000-0000-00000000000e',
   '5a000000-0000-0000-0000-00000000000b', 'profile', null, 'staff_moderator', 'spam', null);

CREATE FUNCTION pg_temp.act_as(p_user uuid) RETURNS void LANGUAGE sql AS
  $$ SELECT set_config('request.jwt.claim.sub', p_user::text, true) $$;

CREATE FUNCTION pg_temp.expect(p_what text, p_is_true boolean) RETURNS void LANGUAGE plpgsql AS
  $$ BEGIN IF p_is_true IS NOT TRUE THEN RAISE EXCEPTION 'failed: %', p_what; END IF; END $$;

-- Runs a statement that must be refused for lack of rights.
CREATE FUNCTION pg_temp.expect_refused(p_sql text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE p_sql;
  RAISE EXCEPTION 'was not refused: %', p_sql USING ERRCODE = 'ZZ001';
EXCEPTION WHEN insufficient_privilege THEN NULL;
END;
$$;

DO $$
DECLARE
  v_admin uuid := '5a000000-0000-0000-0000-00000000000a';
  v_mod uuid := '5a000000-0000-0000-0000-00000000000b';
  v_c uuid := '5a000000-0000-0000-0000-00000000000c';
  v_d uuid := '5a000000-0000-0000-0000-00000000000d';
  v_role text;
  v_table text;
  v_function regprocedure;
  v_call text;
  v_admin_calls text[];
  v_staff_calls text[];
  v_answer jsonb;
  v_before timestamptz;
  v_value integer;
BEGIN
  -- Tables and helpers are closed, and guests cannot call anything.
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    FOREACH v_table IN ARRAY ARRAY['public.staff', 'public.staff_decisions', 'public.testers'] LOOP
      PERFORM pg_temp.expect(v_role || ' has no access to ' || v_table,
        NOT has_table_privilege(v_role, v_table, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE'));
    END LOOP;
    FOREACH v_function IN ARRAY ARRAY[
      'public.is_suspended(uuid)', 'public.own_staff_role()', 'public.require_staff(boolean)',
      'public.staff_may_act_on(uuid)', 'public.staff_visible_reports()', 'public.close_reports(uuid, text)'
    ]::regprocedure[] LOOP
      PERFORM pg_temp.expect(v_role || ' cannot call ' || v_function,
        NOT has_function_privilege(v_role, v_function, 'EXECUTE'));
    END LOOP;
  END LOOP;
  FOR v_function IN SELECT oid::regprocedure FROM pg_proc
                     WHERE pronamespace = 'public'::regnamespace AND proname LIKE 'staff\_%' LOOP
    PERFORM pg_temp.expect('anon cannot call ' || v_function,
      NOT has_function_privilege('anon', v_function, 'EXECUTE'));
  END LOOP;

  v_admin_calls := ARRAY[
    format('select public.staff_mark_notified(%L)', v_c),
    format('select public.staff_set_moderator(%L, true)', v_d),
    format('select public.staff_set_tester(%L, true)', v_d),
    format('select public.staff_delete_user(%L, %L)', v_c, 'staff_player_c'),
    'select public.staff_list_settings()',
    'select public.staff_change_setting(''stake_max'', 400)',
    'select public.staff_list_setting_changes()',
    format('select public.staff_decide(%L, ''{adjust_balance}'', ''x'', p_amount => 5)', v_c),
    format('select public.staff_decide(%L, ''{adjust_points}'', ''x'', p_amount => 5)', v_c),
    format('select public.staff_decide(%L, ''{suspend}'', ''x'')', v_c),
    format('select public.staff_decide(%L, ''{suspend}'', ''x'', p_days => 31)', v_c)];
  v_staff_calls := ARRAY[
    'select public.staff_list_reports()',
    'select public.staff_dismiss_report(''5a000000-0000-0000-0000-000000000021'')',
    format('select public.staff_decide(%L, ''{warn}'', ''x'')', v_c),
    'select public.staff_list_decisions()',
    'select public.staff_list_users()',
    format('select public.staff_get_user(%L)', v_c)];

  -- A player is refused everywhere.
  PERFORM pg_temp.act_as(v_d);
  SET LOCAL ROLE authenticated;
  PERFORM pg_temp.expect('a player has no role',
    public.staff_status() = '{"role": null, "open_reports": 0, "unsent_emails": 0}');
  FOREACH v_call IN ARRAY v_admin_calls || v_staff_calls LOOP
    PERFORM pg_temp.expect_refused(v_call);
  END LOOP;

  -- An admin appoints a moderator.
  PERFORM pg_temp.act_as(v_admin);
  PERFORM pg_temp.expect('admin sees three open targets',
    public.staff_status() = '{"role": "admin", "open_reports": 3, "unsent_emails": 0}');
  PERFORM public.staff_set_moderator(v_mod, true);
  PERFORM public.staff_set_moderator(v_admin, false);
  PERFORM pg_temp.expect('an admin cannot be removed', public.staff_status() ->> 'role' = 'admin');

  -- A moderator does not see admin data, reporters, or reports about themselves.
  PERFORM pg_temp.act_as(v_mod);
  FOREACH v_call IN ARRAY v_admin_calls LOOP
    PERFORM pg_temp.expect_refused(v_call);
  END LOOP;
  PERFORM pg_temp.expect('moderator sees two open targets',
    public.staff_status() = '{"role": "moderator", "open_reports": 2, "unsent_emails": 0}');
  PERFORM pg_temp.expect('reports of one profile are together, without the reporters', (
    SELECT jsonb_array_length(r -> 'entries') = 2 AND r::text NOT LIKE '%staff_player_d%'
      FROM public.staff_list_reports() r WHERE r ->> 'target_type' = 'profile'));
  PERFORM pg_temp.expect('moderator sees no email or balance',
    NOT public.staff_get_user(v_c) ?| ARRAY['email', 'balance', 'points', 'last_sign_in_at']);
  PERFORM pg_temp.expect('moderator cannot search by email',
    NOT EXISTS (SELECT 1 FROM public.staff_list_users('player_c@example')));
  FOREACH v_call IN ARRAY ARRAY[v_admin, v_mod] LOOP
    PERFORM pg_temp.expect('moderator is refused against staff',
      public.staff_decide(v_call::uuid, '{warn}', 'x') ->> 'reason' = 'protected');
  END LOOP;
  PERFORM pg_temp.expect('a report about the moderator cannot be closed by them',
    public.staff_dismiss_report('5a000000-0000-0000-0000-000000000024') ->> 'reason' = 'already_resolved');

  -- All measures of a decision happen, or none.
  PERFORM pg_temp.expect('taken name', public.staff_decide(v_c, '{remove_content,rename_user}', 'x',
    '5a000000-0000-0000-0000-000000000021', p_name => 'Staff_Player_D') ->> 'reason' = 'name_taken');
  PERFORM pg_temp.expect('invalid name',
    public.staff_decide(v_c, '{rename_user}', 'x', p_name => 'a b') ->> 'reason' = 'invalid_name');
  RESET ROLE;
  PERFORM pg_temp.expect('the message is still there',
    EXISTS (SELECT 1 FROM public.messages WHERE content = 'rude')
    AND NOT EXISTS (SELECT 1 FROM public.reports WHERE resolved_at IS NOT NULL));
  SET LOCAL ROLE authenticated;

  PERFORM pg_temp.expect('remove and suspend', public.staff_decide(v_c, '{remove_content,suspend}', ' insult ',
    '5a000000-0000-0000-0000-000000000021', p_days => 7) = '{"done": true}');
  PERFORM pg_temp.expect('decided once', public.staff_decide(v_c, '{warn}', 'x',
    '5a000000-0000-0000-0000-000000000021') ->> 'reason' = 'already_resolved');
  PERFORM pg_temp.expect('the message was removed', NOT EXISTS (
    SELECT 1 FROM public.staff_list_reports(false) r WHERE (r ->> 'can_remove')::boolean));
  PERFORM pg_temp.expect('dismissing closes both reports',
    public.staff_dismiss_report('5a000000-0000-0000-0000-000000000023') = '{"done": true}');
  PERFORM pg_temp.expect('dismissing closes both reports: result', public.staff_status() ->> 'open_reports' = '0');
  PERFORM pg_temp.expect('moderator sees no email in decisions',
    (SELECT d -> 'email' = 'null' AND d ->> 'reason' = 'insult' FROM public.staff_list_decisions() d));
  RESET ROLE;
  PERFORM pg_temp.expect('the message is gone', NOT EXISTS (SELECT 1 FROM public.messages WHERE content = 'rude'));

  -- A suspended user cannot reach others with a token that still lives.
  PERFORM pg_temp.act_as(v_c);
  SET LOCAL ROLE authenticated;
  PERFORM pg_temp.expect_refused(format(
    'insert into public.messages (sender_id, receiver_id, content) values (%L, %L, ''x'')', v_c, v_d));
  PERFORM pg_temp.expect_refused('select public.send_team_message(''x'')');
  PERFORM pg_temp.expect_refused('select public.rename_team(''Other name'')');

  PERFORM pg_temp.act_as(v_admin);
  PERFORM pg_temp.expect('suspended users are listed',
    (SELECT array_agg(u ->> 'nickname') FROM public.staff_list_users('', true) u) = ARRAY['staff_player_c']);
  PERFORM pg_temp.expect('suspension without an end', public.staff_decide(v_c, '{suspend}', 'x') = '{"done": true}');
  PERFORM pg_temp.expect('suspension without an end: result', public.staff_get_user(v_c) @> '{"is_suspended": true, "suspended_until": null}');
  PERFORM pg_temp.expect('lifting', public.staff_decide(v_c, '{lift_suspension}', 'x') = '{"done": true}');
  PERFORM pg_temp.expect('lifting: result', public.staff_get_user(v_c) @> '{"is_suspended": false}');
  PERFORM pg_temp.act_as(v_c);
  INSERT INTO public.messages (sender_id, receiver_id, content) VALUES (v_c, v_d, 'polite');

  -- Names, balance, and the emails about decisions.
  PERFORM pg_temp.act_as(v_admin);
  PERFORM pg_temp.expect('team is renamed',
    public.staff_decide(v_c, '{rename_team}', 'x', p_name => ' Good name ') = '{"done": true}');
  PERFORM pg_temp.expect('team is renamed: result', public.staff_get_user(v_c) ->> 'team_name' = 'Good name');
  PERFORM pg_temp.expect('user is renamed',
    public.staff_decide(v_c, '{rename_user}', 'x', p_name => 'Staff_new') = '{"done": true}');
  PERFORM pg_temp.expect('user is renamed: result', public.staff_get_user(v_c) ->> 'nickname' = 'staff_new');
  PERFORM pg_temp.expect('no captain, no team',
    public.staff_decide(v_d, '{rename_team}', 'x', p_name => 'Name') ->> 'reason' = 'no_team');
  PERFORM pg_temp.expect('balance is corrected',
    public.staff_decide(v_c, '{adjust_balance}', 'x', p_amount => 50) = '{"done": true}');
  PERFORM pg_temp.expect('balance is corrected: result', public.staff_get_user(v_c) ->> 'balance' = '50');
  PERFORM pg_temp.expect('balance stays above zero',
    public.staff_decide(v_c, '{adjust_balance}', 'x', p_amount => -51) ->> 'reason' = 'insufficient_balance');
  PERFORM pg_temp.expect('points are corrected',
    public.staff_decide(v_c, '{adjust_points}', 'gift', p_amount => 7) = '{"done": true}');
  PERFORM pg_temp.expect('points are corrected: result',
    public.staff_get_user(v_c) @> '{"points": 7, "balance": 50}');
  PERFORM pg_temp.expect('the correction names the admin', EXISTS (
    SELECT 1 FROM public.staff_list_decisions(v_c) d
     WHERE d @> '{"actions": ["adjust_points"], "amount": 7, "reason": "gift", "staff": "staff_admin"}'));
  PERFORM pg_temp.expect('points stay above zero',
    public.staff_decide(v_c, '{adjust_points}', 'x', p_amount => -8) ->> 'reason' = 'insufficient_balance');
  BEGIN
    PERFORM public.staff_decide(v_c, '{adjust_balance,adjust_points}', 'x', p_amount => 1);
    RAISE EXCEPTION 'one amount was used for two balances' USING ERRCODE = 'ZZ001';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  PERFORM pg_temp.expect('admin finds a user by email',
    (SELECT u ->> 'id' FROM public.staff_list_users('PLAYER_C@example') u) = v_c::text);
  PERFORM public.staff_mark_notified((d ->> 'id')::uuid) FROM public.staff_list_decisions(v_c, true) d;
  PERFORM pg_temp.expect('every email is sent', public.staff_status() ->> 'unsent_emails' = '0');

  -- Settings: limits, rules between them, and no write without a change.
  RESET ROLE;
  SELECT updated_at, value INTO v_before, v_value FROM public.app_settings WHERE key = 'feed_enabled';
  SET LOCAL ROLE authenticated;
  PERFORM public.staff_change_setting('feed_enabled', v_value);
  PERFORM pg_temp.expect('an unchanged setting is not written', (
    SELECT (s ->> 'updated_at')::timestamptz = v_before
      FROM public.staff_list_settings() s WHERE s ->> 'key' = 'feed_enabled'));
  PERFORM pg_temp.expect('out of range',
    public.staff_change_setting('feed_enabled', 2) ->> 'reason' = 'out_of_range');
  PERFORM pg_temp.expect('rules between settings',
    public.staff_change_setting('stake_min', 100000) ->> 'reason' = 'conflict');
  PERFORM pg_temp.expect('a setting changes', public.staff_change_setting('stake_max', 501) = '{"done": true}');
  PERFORM pg_temp.expect('a setting changes: result', public.get_app_settings() ->> 'stake_max' = '501');
  PERFORM pg_temp.expect('a bonus is switched off', public.staff_change_setting('daily_bonus_amount', 0) = '{"done": true}');
  PERFORM pg_temp.expect('a bonus is switched off: result', public.get_app_settings() ->> 'daily_bonus_amount' = '0');
  PERFORM pg_temp.expect('changes name the admin', EXISTS (
    SELECT 1 FROM public.staff_list_setting_changes() l
     WHERE l @> '{"key": "stake_max", "new_value": "501", "changed_by": "staff_admin"}'));

  -- Deleting an account.
  PERFORM pg_temp.expect('nickname is asked for',
    public.staff_delete_user(v_c, 'other') ->> 'reason' = 'wrong_name');
  PERFORM pg_temp.expect('own account is protected',
    public.staff_delete_user(v_admin, 'staff_admin') ->> 'reason' = 'protected');
  PERFORM pg_temp.expect('account is deleted', public.staff_delete_user(v_c, 'staff_new') = '{"done": true}');
  PERFORM pg_temp.expect('account is deleted: result', public.staff_get_user(v_c) IS NULL);

  -- A suspended moderator, and a former one, are ordinary users.
  PERFORM pg_temp.expect('admin suspends a moderator',
    public.staff_decide(v_mod, '{suspend}', 'x', p_days => 1) = '{"done": true}');
  PERFORM pg_temp.act_as(v_mod);
  PERFORM pg_temp.expect_refused('select public.staff_list_reports()');
  PERFORM pg_temp.act_as(v_admin);
  PERFORM public.staff_decide(v_mod, '{lift_suspension}', 'x');
  PERFORM public.staff_set_moderator(v_mod, false);
  PERFORM pg_temp.act_as(v_mod);
  PERFORM pg_temp.expect_refused('select public.staff_list_reports()');
  RESET ROLE;
  PERFORM pg_temp.expect('nothing is left of the deleted user', NOT EXISTS (
    SELECT 1 FROM public.staff_decisions WHERE user_id = v_c));
END;
$$;

SET CONSTRAINTS ALL IMMEDIATE;

ROLLBACK;

\echo 'staff checks: PASS'
