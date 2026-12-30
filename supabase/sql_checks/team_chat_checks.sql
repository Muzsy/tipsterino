\echo 'team chat checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('d9000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;

-- Runs a query with one value as a signed-in user.
CREATE FUNCTION pg_temp.run(p_key text, p_sql text, p_id uuid DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT to_jsonb((' || p_sql || '))' INTO v_answer USING p_id;
  RESET ROLE;
  RETURN v_answer;
END $$;
CREATE FUNCTION pg_temp.send(p_key text, p_text text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb := pg_temp.run(p_key, format('SELECT public.send_team_message(%L)', p_text));
BEGIN
  RETURN coalesce(v_answer ->> 'reason', v_answer ->> 'status');
END $$;
-- What somebody sees, oldest first: "joined b, a: hi".
CREATE FUNCTION pg_temp.chat(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, $q$
    SELECT string_agg(CASE WHEN m ->> 'kind' = 'user'
             THEN right(m ->> 'nickname', 1) || ': ' || coalesce(m ->> 'content', '-')
             ELSE (m ->> 'kind') || coalesce(' ' || right(m ->> 'nickname', 1), '') END, ', ' ORDER BY (m ->> 'seq')::bigint)
      FROM public.get_team_messages() m $q$) #>> '{}';
$$;
CREATE FUNCTION pg_temp.unread(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, 'SELECT public.unread_team_message_count()') #>> '{}';
$$;
-- How many have read what the user wrote, oldest first; - where it is not told.
CREATE FUNCTION pg_temp.read_by(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, $q$
    SELECT string_agg(coalesce(m ->> 'read_by', '-'), ' ' ORDER BY (m ->> 'seq')::bigint)
      FROM public.get_team_messages() m WHERE m ->> 'kind' = 'user' $q$) #>> '{}';
$$;
CREATE FUNCTION pg_temp.message(p_content text) RETURNS uuid LANGUAGE sql AS $$
  SELECT id FROM public.team_messages WHERE content = p_content;
$$;
CREATE FUNCTION pg_temp.join_team(p_key text, p_team uuid) RETURNS void LANGUAGE sql AS $$
  -- Everything runs in one transaction, where now() stands still.
  INSERT INTO public.team_members (team_id, user_id, joined_at) VALUES (p_team, pg_temp.uid(p_key), clock_timestamp());
$$;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT pg_temp.uid(key), jsonb_build_object('nickname', 'chat_test_' || key, 'avatar_key', 'default',
                                            'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c', 'd', 'e']) AS key;

-- ---------------------------------------------------------------------------
-- Privileges: the table only tells that something is new
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_role text;
  v_column text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_table_privilege(v_role, 'public.team_messages', 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE')
       OR has_any_column_privilege(v_role, 'public.team_messages', 'INSERT, UPDATE')
       OR has_function_privilege(v_role, 'public.visible_team_messages()', 'EXECUTE') THEN
      RAISE EXCEPTION '% can access the chat directly', v_role;
    END IF;
  END LOOP;
  FOR v_column IN SELECT attname FROM pg_attribute
                   WHERE attrelid = 'public.team_messages'::regclass AND attnum > 0 AND NOT attisdropped LOOP
    IF has_column_privilege('authenticated', 'public.team_messages', v_column, 'SELECT') <> (v_column IN ('id', 'team_id'))
       OR has_column_privilege('anon', 'public.team_messages', v_column, 'SELECT') THEN
      RAISE EXCEPTION 'wrong privilege on %', v_column;
    END IF;
  END LOOP;
  IF has_function_privilege('anon', 'public.get_team_messages(integer, bigint)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.send_team_message(text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon can use the chat';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_publication_tables
                  WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'team_messages') THEN
    RAISE EXCEPTION 'the chat is not live';
  END IF;
  BEGIN
    PERFORM pg_temp.send('a', 'hi');
    RAISE EXCEPTION 'the chat works while teams are off' USING ERRCODE = 'ZZ001';
  EXCEPTION WHEN object_not_in_prerequisite_state THEN RESET ROLE;
  END;
END;
$$;
UPDATE public.app_settings SET value = 1 WHERE key = 'teams_enabled';

-- ---------------------------------------------------------------------------
-- Writing, reading, unread messages, blocks, the captain, reports
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_team uuid;
  v_seq bigint;
BEGIN
  PERFORM pg_temp.expect('without a team', pg_temp.send('a', 'hi'), 'no_team');
  v_team := (pg_temp.run('a', 'SELECT public.create_team(''Chat team'')') -> 'team' ->> 'id')::uuid;
  PERFORM pg_temp.expect('nothing yet', pg_temp.chat('a'), NULL);
  PERFORM pg_temp.join_team('b', v_team);
  PERFORM pg_temp.expect('empty', pg_temp.send('a', E' \n '), 'invalid');
  PERFORM pg_temp.expect('too long', pg_temp.send('a', repeat('x', 2001)), 'invalid');
  PERFORM pg_temp.expect('sent', pg_temp.send('a', E' first\n'), 'sent');
  PERFORM pg_temp.join_team('c', v_team);
  PERFORM pg_temp.send('b', 'second');
  PERFORM pg_temp.expect('chat of a', pg_temp.chat('a'), 'joined b, a: first, joined c, b: second');
  PERFORM pg_temp.expect('chat since joining', pg_temp.chat('c'), 'joined c, b: second');
  PERFORM pg_temp.expect('chat of a stranger', pg_temp.chat('d'), NULL);

  -- The signal of realtime follows the same line.
  PERFORM pg_temp.expect('signal of a member', pg_temp.run('c', 'SELECT count(id) FROM public.team_messages')::text, '4');
  PERFORM pg_temp.expect('signal of a stranger', pg_temp.run('d', 'SELECT count(id) FROM public.team_messages')::text, '0');

  -- Pages.
  v_seq := (SELECT seq FROM public.team_messages WHERE content = 'second');
  PERFORM pg_temp.expect('page', pg_temp.run('a', format(
    'SELECT string_agg(m ->> ''kind'', '' '') FROM public.get_team_messages(2, %s) m', v_seq)) #>> '{}', 'joined user');

  -- Unread: only what others wrote.
  PERFORM pg_temp.expect('unread of a', pg_temp.unread('a'), '1');
  PERFORM pg_temp.expect('unread of b', pg_temp.unread('b'), '1');
  PERFORM pg_temp.run('a', format('SELECT public.mark_team_chat_read(%s)::text', v_seq + 1000));
  PERFORM pg_temp.expect('all read', pg_temp.unread('a'), '0');
  PERFORM pg_temp.expect('read by a', pg_temp.read_by('b'), '- 1');
  PERFORM pg_temp.expect('not told to others', pg_temp.read_by('a'), '0 -');
  PERFORM pg_temp.run('c', format('SELECT public.mark_team_chat_read(%s)::text', v_seq));
  PERFORM pg_temp.expect('read by a and c', pg_temp.read_by('b'), '- 2');
  PERFORM pg_temp.expect('c joined after the first', pg_temp.read_by('a'), '0 -');
  PERFORM pg_temp.send('c', 'third');
  PERFORM pg_temp.expect('a new one after reading ahead', pg_temp.unread('a'), '1');
  PERFORM pg_temp.run('a', 'SELECT public.mark_team_chat_read(1)::text');
  PERFORM pg_temp.expect('reading does not go back', pg_temp.unread('a'), '1');

  -- Reports copy the text, and only of what one can see.
  PERFORM pg_temp.expect('report', pg_temp.run('a', 'SELECT public.report_content(''team_message'', $1, ''spam'')',
    pg_temp.message('third'))::text, '{"reported": true}');
  PERFORM pg_temp.expect('report again', pg_temp.run('a', 'SELECT public.report_content(''team_message'', $1, ''spam'')',
    pg_temp.message('third')) ->> 'reason', 'duplicate');
  PERFORM pg_temp.expect('report of the team', pg_temp.run('b', 'SELECT public.report_content(''team'', $1, ''offensive'')', v_team)::text,
    '{"reported": true}');
  PERFORM pg_temp.expect('reports', (SELECT string_agg(target_type || ' ' || right(reported_user_id::text, 1) || ' ' || content, ', ' ORDER BY target_type)
    FROM public.reports WHERE reporter_id IN (pg_temp.uid('a'), pg_temp.uid('b'))), 'team a Chat team, team_message c third');
  BEGIN
    PERFORM pg_temp.run('d', 'SELECT public.report_content(''team_message'', $1, ''spam'')', pg_temp.message('third'));
    RAISE EXCEPTION 'a stranger can report' USING ERRCODE = 'ZZ001';
  EXCEPTION WHEN no_data_found THEN RESET ROLE;
  END;
  BEGIN
    PERFORM pg_temp.run('a', 'SELECT public.report_content(''team'', $1, ''spam'')', v_team);
    RAISE EXCEPTION 'the captain can report the own team' USING ERRCODE = 'ZZ001';
  EXCEPTION WHEN no_data_found THEN RESET ROLE;
  END;

  -- Only the captain deletes, and the place stays.
  PERFORM pg_temp.expect('delete by a member', pg_temp.run('b', 'SELECT public.delete_team_message($1)', pg_temp.message('third'))::text, 'false');
  PERFORM pg_temp.expect('delete by the captain', pg_temp.run('a', 'SELECT public.delete_team_message($1)', pg_temp.message('third'))::text, 'true');
  PERFORM pg_temp.expect('after deleting', pg_temp.chat('c'), 'joined c, b: second, c: -');
  PERFORM pg_temp.expect('deleted is not unread', pg_temp.unread('a'), '0');

  -- A blocked pair: neither sees the other's messages, the others see both.
  INSERT INTO public.blocks (blocker_id, blocked_id) VALUES (pg_temp.uid('b'), pg_temp.uid('c'));
  PERFORM pg_temp.send('b', 'fourth');
  PERFORM pg_temp.expect('chat of the blocked', pg_temp.chat('c'), 'joined c, c: -');
  PERFORM pg_temp.expect('chat of the blocker', pg_temp.chat('b'), 'joined b, a: first, b: second, b: fourth');
  PERFORM pg_temp.expect('unread of the blocked', pg_temp.unread('c'), '0');
  PERFORM pg_temp.expect('reading of the blocked, a deleted one', pg_temp.read_by('b') || ', ' || pg_temp.read_by('c'), '- 1 0, -');

  -- Leaving: no more access, and coming back starts again from there.
  PERFORM pg_temp.run('b', 'SELECT public.leave_team()');
  PERFORM pg_temp.expect('after leaving', pg_temp.chat('b'), NULL);
  PERFORM pg_temp.expect('signal after leaving', pg_temp.run('b', 'SELECT count(id) FROM public.team_messages')::text, '0');
  PERFORM pg_temp.join_team('b', v_team);
  PERFORM pg_temp.expect('coming back', pg_temp.chat('b'), 'joined b');
  -- A deleted account takes its messages along.
  DELETE FROM auth.users WHERE id = pg_temp.uid('b');
  PERFORM pg_temp.expect('after a deleted account', pg_temp.chat('a'), 'a: first, joined c, c: -');

  -- Too many at once.
  DELETE FROM public.rpc_rate_limit_state WHERE user_id = pg_temp.uid('a');
  FOR i IN 1..20 LOOP PERFORM pg_temp.send('a', 'flood'); END LOOP;
  PERFORM pg_temp.expect('flood', pg_temp.send('a', 'flood'), 'rate_limited');

  -- The last one out: nothing remains.
  PERFORM pg_temp.run('a', 'SELECT public.leave_team()');
  PERFORM pg_temp.run('c', 'SELECT public.leave_team()');
  PERFORM pg_temp.expect('closed team', (SELECT count(*)::text FROM public.team_messages WHERE team_id = v_team), '0');
END;
$$;

-- ---------------------------------------------------------------------------
-- The weekly match in the chat
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_team uuid;
  v_round uuid;
  v_messages jsonb;
BEGIN
  INSERT INTO public.leagues (id, name) VALUES (-1, 'Chat test league');
  INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team, synced_at)
  VALUES (-1, -1, 2031, now() + interval '1 day', 'NS', 'Home', 'Away', now());
  v_team := (pg_temp.run('d', 'SELECT public.create_team(''Match team'')') -> 'team' ->> 'id')::uuid;
  PERFORM pg_temp.join_team('e', v_team);
  INSERT INTO public.team_rounds (week, postponed_wait_hours) VALUES ('2031-01-13', 48) RETURNING id INTO v_round;
  INSERT INTO public.team_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at)
  VALUES (v_round, -1, 2, 3.5, 4, now() + interval '1 day');
  PERFORM public.pair_teams(v_round);
  PERFORM pg_temp.run('d', format('SELECT public.submit_team_tips(%L, ''[{"fixture_id": -1, "outcome": "home"}]'')', v_round));
  PERFORM pg_temp.run('e', format('SELECT public.submit_team_tips(%L, ''[{"fixture_id": -1, "outcome": "draw"}]'')', v_round));
  UPDATE public.fixtures SET status = 'FT', home_goals = 2, away_goals = 1, kickoff_at = now() - interval '3 hours', synced_at = now() WHERE id = -1;
  UPDATE public.team_round_fixtures SET original_kickoff_at = now() - interval '3 hours';
  UPDATE public.team_tips SET submitted_at = now() - interval '4 hours';
  PERFORM public.settle_team_rounds();
  PERFORM pg_temp.expect('events', pg_temp.chat('d'), 'joined e, round, match, result');
  v_messages := pg_temp.run('d', 'SELECT jsonb_object_agg(m ->> ''kind'', m -> ''data'') FROM public.get_team_messages() m');
  IF v_messages @> '{"match": {"home_team": "Home", "away_team": "Away", "home_goals": 2, "away_goals": 1, "result": "home", "hits": ["chat_test_d"]},
                     "result": {"my_points": 0.67, "opponent_kind": "favourites", "their_points": 2.00, "result": "lost"}}' IS NOT TRUE THEN
    RAISE EXCEPTION 'wrong events: %', v_messages;
  END IF;
  PERFORM pg_temp.expect('events are not unread', pg_temp.unread('d'), '0');
END;
$$;

-- ---------------------------------------------------------------------------
-- Switched off, even a member of a team can call nothing
-- ---------------------------------------------------------------------------
UPDATE public.app_settings SET value = 0 WHERE key = 'teams_enabled';
DO $$
DECLARE
  v_function record;
  v_answer text;
  v_count integer := 0;
BEGIN
  FOR v_function IN
    SELECT p.proname, (SELECT coalesce(string_agg('NULL::' || format_type(t, NULL), ', '), '')
                         FROM unnest(p.proargtypes) t) AS args
      FROM pg_proc p
     WHERE p.pronamespace = 'public'::regnamespace AND p.proname LIKE '%team%'
       AND has_function_privilege('authenticated', p.oid, 'EXECUTE')
       AND p.proname <> 'is_team_member' -- Of the policy, tested below.
  LOOP
    v_answer := 'an answer';
    BEGIN
      PERFORM pg_temp.run('d', format('SELECT count(*) FROM public.%I(%s)', v_function.proname, v_function.args));
    EXCEPTION WHEN OTHERS THEN
      v_answer := SQLERRM;
    END;
    RESET ROLE;
    PERFORM pg_temp.expect(v_function.proname || ' while off', v_answer, 'teams_disabled');
    v_count := v_count + 1;
  END LOOP;
  IF v_count < 15 THEN
    RAISE EXCEPTION 'only % functions of teams were tried', v_count;
  END IF;
  PERFORM pg_temp.expect('signals while off',
    pg_temp.run('d', 'SELECT count(id) FROM public.team_messages')::text, '0');
END;
$$;

ROLLBACK;

\echo 'team chat checks: PASS'
