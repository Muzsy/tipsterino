\echo 'teams checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('d7000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;

CREATE FUNCTION pg_temp.register(p_key text, p_invite text DEFAULT NULL) RETURNS void LANGUAGE sql AS $$
  INSERT INTO auth.users (id, email_confirmed_at, raw_user_meta_data)
  VALUES (pg_temp.uid(p_key), now(),
          jsonb_strip_nulls(jsonb_build_object(
            'nickname', 'team_test_' || p_key, 'avatar_key', 'default', 'invite_code', p_invite,
            'consents', '["adult","terms","privacy"]'::jsonb)));
$$;

-- Null key: a guest.
CREATE FUNCTION pg_temp.run(p_key text, p_sql text, p_text text DEFAULT NULL, p_id uuid DEFAULT NULL)
  RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', coalesce(pg_temp.uid(p_key)::text, ''), true);
  IF p_key IS NULL THEN SET LOCAL ROLE anon; ELSE SET LOCAL ROLE authenticated; END IF;
  EXECUTE 'SELECT to_jsonb(public.' || p_sql || ')' INTO v_answer USING p_text, p_id;
  RESET ROLE;
  RETURN v_answer;
END $$;

-- The current members of a user's team, the captain in capitals: "Abc".
CREATE FUNCTION pg_temp.team(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT string_agg(CASE WHEN m.is_captain THEN upper(right(m.user_id::text, 1)) ELSE right(m.user_id::text, 1) END,
                    '' ORDER BY m.is_captain DESC, m.user_id)
    FROM public.team_members m
   WHERE m.left_at IS NULL
     AND m.team_id = (SELECT team_id FROM public.team_members WHERE user_id = pg_temp.uid(p_key) AND left_at IS NULL);
$$;
CREATE FUNCTION pg_temp.member(p_key text) RETURNS uuid LANGUAGE sql AS $$
  SELECT id FROM public.team_members WHERE user_id = pg_temp.uid(p_key) AND left_at IS NULL;
$$;
CREATE FUNCTION pg_temp.code(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, 'get_team_invite_code()') #>> '{}';
$$;
CREATE FUNCTION pg_temp.join(p_key text, p_code text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, 'join_team($1)', p_code) ->> 'status';
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;

SELECT pg_temp.register(key) FROM unnest(ARRAY['a', 'b', 'c', 'd', 'e', 'f']) AS key;

-- ---------------------------------------------------------------------------
-- Privileges, and the switch: off until somebody turns it on
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_role text;
  v_function regprocedure;
  v_call text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_table_privilege(v_role, 'public.teams', 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE')
       OR has_table_privilege(v_role, 'public.team_members', 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE') THEN
      RAISE EXCEPTION '% can access the tables of teams', v_role;
    END IF;
    FOREACH v_function IN ARRAY ARRAY[
      'public.team_caller()', 'public.last_active_at(uuid)', 'public.add_team_event(uuid, text, uuid)',
      'public.make_captain(uuid)', 'public.tidy_team(uuid)',
      'public.end_membership(public.team_members, boolean)', 'public.team_to_json(uuid, uuid)',
      'public.find_team_invite(text, uuid)', 'public.join_team_by_code(text, uuid)',
      'public.lock_own_membership()', 'public.replace_idle_captains()']::regprocedure[] LOOP
      IF has_function_privilege(v_role, v_function, 'EXECUTE') THEN
        RAISE EXCEPTION '% can call %', v_role, v_function;
      END IF;
    END LOOP;
  END LOOP;
  FOREACH v_function IN ARRAY ARRAY[
    'public.get_team()', 'public.create_team(text)', 'public.join_team(text)', 'public.leave_team()',
    'public.rename_team(text)', 'public.remove_team_member(uuid)', 'public.hand_over_team(uuid)',
    'public.reset_team_invites()', 'public.get_team_invite_code()']::regprocedure[] LOOP
    IF has_function_privilege('anon', v_function, 'EXECUTE') THEN
      RAISE EXCEPTION 'anon can call %', v_function;
    END IF;
  END LOOP;
  IF NOT EXISTS (SELECT 1 FROM cron.job WHERE active AND jobname = 'replace-idle-captains') THEN
    RAISE EXCEPTION 'the scheduled job is missing';
  END IF;

  IF public.app_setting('teams_enabled') <> 0 THEN
    RAISE EXCEPTION 'teams are not off by default';
  END IF;
  FOREACH v_call IN ARRAY ARRAY['get_team()', 'create_team(''Kispad'')', 'join_team(''aaaaaaaaaa'')',
                                'leave_team()', 'rename_team(''Kispad'')', 'get_team_invite_code()'] LOOP
    BEGIN
      PERFORM pg_temp.run('a', v_call);
      RAISE EXCEPTION '% works while teams are off', v_call USING ERRCODE = 'ZZ001';
    EXCEPTION WHEN object_not_in_prerequisite_state THEN RESET ROLE;
    END;
  END LOOP;
  UPDATE public.app_settings SET value = 1 WHERE key = 'teams_enabled';
END;
$$;

-- ---------------------------------------------------------------------------
-- Founding, joining, the rights of the captain
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_name text;
  v_answer jsonb;
  v_code_a text;
  v_code_b text;
BEGIN
  FOREACH v_name IN ARRAY ARRAY['', '  ab  ', repeat('x', 31), E'Kis\npad'] LOOP
    PERFORM pg_temp.expect('name ' || v_name, pg_temp.run('a', 'create_team($1)', v_name) ->> 'reason', 'invalid_name');
  END LOOP;
  PERFORM pg_temp.expect('missing name', pg_temp.run('a', 'create_team(NULL)') ->> 'reason', 'invalid_name');

  v_answer := pg_temp.run('a', 'create_team($1)', '  Keddi Kispad ');
  IF v_answer @> '{"status": "created", "team": {"name": "Keddi Kispad", "is_captain": true, "max_members": 10,
        "members": [{"nickname": "team_test_a", "is_me": true, "is_captain": true, "is_resting": false}]}}' IS NOT TRUE THEN
    RAISE EXCEPTION 'wrong new team: %', v_answer;
  END IF;
  PERFORM pg_temp.expect('second team', pg_temp.run('a', 'create_team($1)', 'Másik') ->> 'reason', 'in_team');
  PERFORM pg_temp.expect('without a team', pg_temp.run('b', 'get_team()')::text, NULL);
  PERFORM pg_temp.expect('no code without a team', pg_temp.code('b'), NULL);

  -- The page of the link, for guests too.
  v_code_a := pg_temp.code('a');
  PERFORM pg_temp.expect('same code', pg_temp.code('a'), v_code_a);
  v_answer := pg_temp.run(NULL, 'get_invite($1)', v_code_a);
  IF v_answer IS DISTINCT FROM '{"kind": "team", "nickname": "team_test_a", "avatar_key": "default",
       "team_name": "Keddi Kispad", "member_count": 1, "max_members": 10}'::jsonb THEN
    RAISE EXCEPTION 'wrong invite page: %', v_answer;
  END IF;
  -- A team code is not a friend code.
  PERFORM pg_temp.expect('as a friend code', pg_temp.run('b', 'redeem_invite($1)', v_code_a) ->> 'status', 'invalid');

  PERFORM pg_temp.expect('joining', pg_temp.join('b', upper(v_code_a)), 'joined');
  PERFORM pg_temp.expect('joining again', pg_temp.join('b', v_code_a), 'member');
  PERFORM pg_temp.expect('nonsense', pg_temp.join('c', 'aaaaaaaaaa'), 'invalid');
  -- Any member can invite.
  v_code_b := pg_temp.code('b');
  PERFORM pg_temp.expect('through a member', pg_temp.join('c', v_code_b), 'joined');
  PERFORM pg_temp.run('d', 'create_team($1)', 'Iroda FC');
  PERFORM pg_temp.expect('from another team', pg_temp.join('d', v_code_a), 'in_team');
  PERFORM pg_temp.expect('team', pg_temp.team('a'), 'Abc');

  -- A full team.
  UPDATE public.app_settings SET value = 3 WHERE key = 'team_max_members';
  PERFORM pg_temp.expect('full', pg_temp.join('e', v_code_a), 'full');
  UPDATE public.app_settings SET value = 10 WHERE key = 'team_max_members';

  -- Only the captain manages, and only the own team.
  PERFORM pg_temp.expect('rename by a member', pg_temp.run('b', 'rename_team($1)', 'Miénk')::text, 'false');
  PERFORM pg_temp.expect('removal by a member', pg_temp.run('b', 'remove_team_member($2)', NULL, pg_temp.member('c'))::text, 'false');
  PERFORM pg_temp.expect('handover by a member', pg_temp.run('b', 'hand_over_team($2)', NULL, pg_temp.member('b'))::text, 'false');
  PERFORM pg_temp.expect('reset by a member', pg_temp.run('b', 'reset_team_invites()')::text, 'false');
  PERFORM pg_temp.expect('removal from another team', pg_temp.run('d', 'remove_team_member($2)', NULL, pg_temp.member('c'))::text, 'false');
  PERFORM pg_temp.expect('handover to another team', pg_temp.run('a', 'hand_over_team($2)', NULL, pg_temp.member('d'))::text, 'false');
  PERFORM pg_temp.expect('removing oneself', pg_temp.run('a', 'remove_team_member($2)', NULL, pg_temp.member('a'))::text, 'false');
  PERFORM pg_temp.expect('bad rename', pg_temp.run('a', 'rename_team($1)', ' x ')::text, 'false');
  PERFORM pg_temp.expect('rename', pg_temp.run('a', 'rename_team($1)', 'Új Kispad ')::text, 'true');
  PERFORM pg_temp.expect('new name', pg_temp.run('c', 'get_team()') ->> 'name', 'Új Kispad');

  -- Removed: a notice, the own code dies, only the captain can call back.
  PERFORM pg_temp.expect('removal', pg_temp.run('a', 'remove_team_member($2)', NULL, pg_temp.member('b'))::text, 'true');
  PERFORM pg_temp.expect('team without b', pg_temp.team('a'), 'Ac');
  PERFORM pg_temp.expect('code of the removed', pg_temp.join('e', v_code_b), 'invalid');
  PERFORM pg_temp.expect('back through a member', pg_temp.join('b', pg_temp.code('c')), 'invalid');
  PERFORM pg_temp.expect('page for the removed', pg_temp.run('b', 'get_invite($1)', pg_temp.code('c'))::text, NULL);
  PERFORM pg_temp.expect('notice', (SELECT string_agg(code || ' ' || (payload ->> 'team_name'), ',')
    FROM public.user_events WHERE type = 'team' AND user_id = pg_temp.uid('b')), 'removed Új Kispad');
  PERFORM pg_temp.expect('back through the captain', pg_temp.join('b', v_code_a), 'joined');

  -- New links for everybody.
  PERFORM pg_temp.expect('reset', pg_temp.run('a', 'reset_team_invites()')::text, 'true');
  PERFORM pg_temp.expect('old link', pg_temp.join('e', v_code_a), 'invalid');
  IF pg_temp.code('a') = v_code_a THEN
    RAISE EXCEPTION 'the link is the old one';
  END IF;

  PERFORM pg_temp.expect('handover', pg_temp.run('a', 'hand_over_team($2)', NULL, pg_temp.member('b'))::text, 'true');
  PERFORM pg_temp.expect('new captain', pg_temp.team('a'), 'Bac');
END;
$$;

-- ---------------------------------------------------------------------------
-- Rest, a captain who disappeared, leaving
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_team uuid := (SELECT team_id FROM public.team_members WHERE id = pg_temp.member('a'));
BEGIN
  -- b, the captain, and a have not played for long. Then a claims a bonus.
  UPDATE public.team_members SET joined_at = now() - interval '20 days' WHERE team_id = v_team;
  PERFORM pg_temp.expect('nobody active', public.replace_idle_captains()::text, '0');
  UPDATE public.team_members SET joined_at = now() - interval '13 days' WHERE id = pg_temp.member('c');
  INSERT INTO public.reward_grants (user_id, code, amount) VALUES (pg_temp.uid('a'), 'signup_bonus', 0)
    ON CONFLICT DO NOTHING;
  PERFORM pg_temp.expect('resting', (
    SELECT string_agg(right(m ->> 'nickname', 1), '') FROM jsonb_array_elements(pg_temp.run('a', 'get_team()') -> 'members') m
     WHERE (m ->> 'is_resting')::boolean), 'b');
  UPDATE public.app_settings SET value = 0 WHERE key = 'teams_enabled';
  PERFORM pg_temp.expect('idle captain while off', public.replace_idle_captains()::text, '0');
  UPDATE public.app_settings SET value = 1 WHERE key = 'teams_enabled';
  PERFORM pg_temp.expect('idle captain', public.replace_idle_captains()::text, '1');
  PERFORM pg_temp.expect('the most active takes over', pg_temp.team('c'), 'Abc');
  PERFORM pg_temp.expect('nothing more to do', public.replace_idle_captains()::text, '0');

  -- The captain leaves: c was active later than b. The last one closes the team.
  PERFORM pg_temp.expect('leaving', pg_temp.run('a', 'leave_team()')::text, 'true');
  PERFORM pg_temp.expect('leaving again', pg_temp.run('a', 'leave_team()')::text, 'false');
  PERFORM pg_temp.expect('successor', pg_temp.team('b'), 'Cb');
  PERFORM pg_temp.run('c', 'leave_team()');
  PERFORM pg_temp.expect('one left', pg_temp.team('b'), 'B');
  PERFORM pg_temp.code('b');
  PERFORM pg_temp.run('b', 'leave_team()');
  IF NOT EXISTS (SELECT 1 FROM public.teams WHERE id = v_team AND closed_at IS NOT NULL AND name IS NULL)
     OR EXISTS (SELECT 1 FROM public.invites WHERE team_id = v_team) THEN
    RAISE EXCEPTION 'the empty team is not closed';
  END IF;
  -- Free to start again.
  PERFORM pg_temp.expect('new team', pg_temp.run('b', 'create_team($1)', 'Harmadik') ->> 'status', 'created');
END;
$$;

-- ---------------------------------------------------------------------------
-- Blocks, registration, deleted accounts
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_code text := pg_temp.code('d');
  v_member jsonb;
BEGIN
  -- e blocked d: neither gets into the team of the other, whoever invites.
  PERFORM pg_temp.join('f', v_code);
  PERFORM pg_temp.run('e', 'block_user($2)::text', NULL, pg_temp.uid('d'));
  PERFORM pg_temp.expect('blocked', pg_temp.join('e', pg_temp.code('f')), 'invalid');
  PERFORM pg_temp.expect('page for the blocked', pg_temp.run('e', 'get_invite($1)', pg_temp.code('f'))::text, NULL);
  PERFORM pg_temp.expect('page for others', pg_temp.run('c', 'get_invite($1)', pg_temp.code('f')) ->> 'member_count', '2');

  -- A block inside the team hides who it is, but the captain can still remove them.
  PERFORM pg_temp.run('d', 'block_user($2)::text', NULL, pg_temp.uid('f'));
  SELECT m INTO v_member FROM jsonb_array_elements(pg_temp.run('d', 'get_team()') -> 'members') m
   WHERE m ->> 'is_me' = 'false';
  IF v_member @> '{"user_id": null, "nickname": null, "avatar_key": null}' IS NOT TRUE THEN
    RAISE EXCEPTION 'a blocked member is visible: %', v_member;
  END IF;
  PERFORM pg_temp.expect('removing the blocked',
    pg_temp.run('d', 'remove_team_member($2)', NULL, (v_member ->> 'member_id')::uuid)::text, 'true');

  -- Registration with a team code leads into the team, without a friend request.
  PERFORM pg_temp.register('7', v_code);
  PERFORM pg_temp.expect('registered', pg_temp.team('d'), 'D7');
  IF EXISTS (SELECT 1 FROM public.friends WHERE pg_temp.uid('7') IN (user_id, friend_id)) THEN
    RAISE EXCEPTION 'a team code sent a friend request';
  END IF;
  -- Friend codes still work, and nothing stops a registration.
  PERFORM pg_temp.register('8', pg_temp.run('d', 'get_invite_code()') #>> '{}');
  PERFORM pg_temp.expect('friend code', (SELECT status FROM public.friends WHERE friend_id = pg_temp.uid('8')), 'pending');
  UPDATE public.app_settings SET value = 0 WHERE key = 'teams_enabled';
  PERFORM pg_temp.register('9', v_code);
  PERFORM pg_temp.expect('while off', pg_temp.team('9'), NULL);
  PERFORM pg_temp.expect('page while off', pg_temp.run(NULL, 'get_invite($1)', v_code)::text, NULL);
  UPDATE public.app_settings SET value = 1 WHERE key = 'teams_enabled';

  -- The account of the captain, then of the last member.
  DELETE FROM auth.users WHERE id = pg_temp.uid('d');
  PERFORM pg_temp.expect('after the captain', pg_temp.team('7'), '7');
  PERFORM pg_temp.expect('is captain', pg_temp.run('7', 'get_team()') ->> 'is_captain', 'true');
  DELETE FROM auth.users WHERE id = pg_temp.uid('7');
  IF EXISTS (SELECT 1 FROM public.teams WHERE name = 'Iroda FC') THEN
    RAISE EXCEPTION 'the team outlived its members';
  END IF;
END;
$$;

ROLLBACK;

\echo 'teams checks: PASS'
