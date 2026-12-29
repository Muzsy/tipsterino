\echo 'team challenges checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('dc000000-0000-0000-0000-0000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
-- Runs a query as a signed-in user.
CREATE FUNCTION pg_temp.run(p_key text, p_sql text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT to_jsonb((' || p_sql || '))' INTO v_answer;
  RESET ROLE;
  RETURN v_answer;
END $$;
-- A team of users "a1", "a2"... named after the letter.
CREATE FUNCTION pg_temp.found(p_letter text, p_count integer) RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_id uuid;
BEGIN
  INSERT INTO auth.users (id, raw_user_meta_data)
  SELECT pg_temp.uid(p_letter || i),
         jsonb_build_object('nickname', 'rival_test_' || p_letter || i, 'avatar_key', 'default',
                            'consents', '["adult","terms","privacy"]'::jsonb)
    FROM generate_series(1, p_count) AS i;
  INSERT INTO public.teams (name) VALUES ('Rival ' || p_letter) RETURNING id INTO v_id;
  INSERT INTO public.team_members (team_id, user_id, is_captain, joined_at)
  SELECT v_id, pg_temp.uid(p_letter || i), i = 1, now() - interval '1 day' FROM generate_series(1, p_count) AS i;
END $$;
CREATE FUNCTION pg_temp.team(p_letter text) RETURNS uuid LANGUAGE sql AS $$
  SELECT id FROM public.teams WHERE name = 'Rival ' || p_letter;
$$;
CREATE FUNCTION pg_temp.challenge(p_key text, p_letter text) RETURNS text LANGUAGE sql AS $$
  SELECT coalesce(a ->> 'reason', a ->> 'status')
    FROM pg_temp.run(p_key, format('public.challenge_team(%L)', pg_temp.team(p_letter))) a;
$$;
CREATE FUNCTION pg_temp.answer(p_key text, p_from text, p_to text, p_accept boolean) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, format('public.answer_team_challenge(%L, %L)', (
    SELECT id FROM public.team_challenges
     WHERE challenger_team_id = pg_temp.team(p_from) AND challenged_team_id = pg_temp.team(p_to)), p_accept)) #>> '{}';
$$;
-- The test teams on the list: "b, c!", with ! after a challenged one.
CREATE FUNCTION pg_temp.list(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT coalesce(pg_temp.run(p_key, $q$SELECT string_agg(right(t ->> 'name', 1) || CASE WHEN (t ->> 'is_challenged')::boolean THEN '!' ELSE '' END, ', ' ORDER BY t ->> 'name')
                                 FROM public.list_challengeable_teams() t WHERE t ->> 'name' LIKE 'Rival _'$q$) #>> '{}', '');
$$;
CREATE FUNCTION pg_temp.read(p_key text) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, 'public.get_team_challenges()');
$$;
-- The kinds of the chat about challenges, oldest first.
CREATE FUNCTION pg_temp.news(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, $q$SELECT string_agg(concat_ws(' ', substr(m ->> 'kind', 11), right(m ->> 'nickname', 2), right(m -> 'data' ->> 'team_name', 1)), ', ' ORDER BY (m ->> 'seq')::bigint)
                                 FROM public.get_team_messages() m WHERE m ->> 'kind' LIKE 'challenge%'$q$) #>> '{}';
$$;
CREATE FUNCTION pg_temp.events(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT string_agg(code || ' ' || right(payload ->> 'opponent_name', 1), ', ' ORDER BY code, payload ->> 'opponent_name')
    FROM public.user_events WHERE user_id = pg_temp.uid(p_key) AND type = 'team';
$$;

-- Only the teams of this test.
UPDATE public.teams SET is_listed = false;
UPDATE public.app_settings SET value = 1 WHERE key IN ('teams_enabled', 'team_challenges_enabled');
SELECT pg_temp.found('a', 3), pg_temp.found('b', 4), pg_temp.found('c', 3), pg_temp.found('d', 3),
       pg_temp.found('e', 5), pg_temp.found('f', 2);

-- ---------------------------------------------------------------------------
-- Privileges and the switch
-- ---------------------------------------------------------------------------
DO $$
DECLARE v_function regprocedure; v_call text;
BEGIN
  IF has_any_column_privilege('authenticated', 'public.team_challenges', 'SELECT, INSERT, UPDATE')
     OR has_any_column_privilege('anon', 'public.team_challenges', 'SELECT, INSERT, UPDATE') THEN
    RAISE EXCEPTION 'the table can be accessed';
  END IF;
  FOREACH v_function IN ARRAY ARRAY[
    'public.agree_on_team_match(uuid, uuid)', 'public.stranger_team_to_json(uuid)', 'public.pairable_teams()',
    'public.next_team_opponent(uuid)', 'public.pair_teams(uuid)', 'public.is_big_enough_team(uuid)',
    'public.add_team_challenge_event(text, uuid, uuid)', 'public.lock_team_challenges()']::regprocedure[] LOOP
    IF has_function_privilege('authenticated', v_function, 'EXECUTE') THEN
      RAISE EXCEPTION 'users can call %', v_function;
    END IF;
  END LOOP;
  FOREACH v_function IN ARRAY ARRAY[
    'public.list_challengeable_teams()', 'public.get_team_challenges()', 'public.challenge_team(uuid)',
    'public.answer_team_challenge(uuid, boolean)', 'public.set_team_listed(boolean)']::regprocedure[] LOOP
    IF has_function_privilege('anon', v_function, 'EXECUTE') THEN
      RAISE EXCEPTION 'anon can call %', v_function;
    END IF;
  END LOOP;

  UPDATE public.app_settings SET value = 0 WHERE key = 'team_challenges_enabled';
  FOREACH v_call IN ARRAY ARRAY[
    'SELECT count(*) FROM public.list_challengeable_teams()', 'public.get_team_challenges()',
    'public.challenge_team(gen_random_uuid())', 'public.answer_team_challenge(gen_random_uuid(), true)',
    'public.set_team_listed(true)'] LOOP
    BEGIN
      PERFORM pg_temp.run('a1', v_call);
      RAISE EXCEPTION 'works while switched off: %', v_call;
    EXCEPTION WHEN object_not_in_prerequisite_state THEN NULL;
    END;
  END LOOP;
  UPDATE public.app_settings SET value = 1 WHERE key = 'team_challenges_enabled';
END $$;

-- ---------------------------------------------------------------------------
-- The list
-- ---------------------------------------------------------------------------
DO $$
DECLARE v_row jsonb;
BEGIN
  PERFORM pg_temp.expect('no small team, not the own', pg_temp.list('a2'), 'b, c, d, e');
  SELECT pg_temp.run('a1', $q$SELECT t FROM public.list_challengeable_teams() t WHERE t ->> 'name' = 'Rival e'$q$) INTO v_row;
  PERFORM pg_temp.expect('what a stranger sees', (SELECT string_agg(k, ',' ORDER BY k) FROM jsonb_object_keys(v_row) k),
                         'crest,draw,is_challenged,lost,member_count,name,team_id,won');
  PERFORM pg_temp.expect('size', v_row ->> 'member_count', '5');
  PERFORM pg_temp.expect('closest size first', right(pg_temp.run('e1',
    $q$SELECT t ->> 'name' FROM public.list_challengeable_teams() t LIMIT 1$q$) #>> '{}', 1), 'b');

  PERFORM pg_temp.expect('only the captain', pg_temp.run('d2', 'public.set_team_listed(false)') #>> '{}', 'false');
  PERFORM pg_temp.expect('captain', pg_temp.run('d1', 'public.set_team_listed(false)') #>> '{}', 'true');
  PERFORM pg_temp.expect('off the list', pg_temp.list('a2'), 'b, c, e');
  PERFORM pg_temp.expect('off the list, by id', pg_temp.challenge('a1', 'd'), 'unavailable');
  PERFORM pg_temp.run('d1', 'public.set_team_listed(true)');

  UPDATE public.team_members SET joined_at = now() - interval '60 days' WHERE team_id = pg_temp.team('d');
  PERFORM pg_temp.expect('resting', pg_temp.list('a2'), 'b, c, e');
  UPDATE public.team_members SET joined_at = now() - interval '1 day' WHERE team_id = pg_temp.team('d');
END $$;

-- ---------------------------------------------------------------------------
-- Challenging and answering
-- ---------------------------------------------------------------------------
DO $$
BEGIN
  PERFORM pg_temp.expect('small team', pg_temp.challenge('f1', 'a'), 'too_small');
  PERFORM pg_temp.expect('the own team', pg_temp.challenge('a1', 'a'), 'unavailable');
  PERFORM pg_temp.expect('small opponent', pg_temp.challenge('a1', 'f'), 'unavailable');
  PERFORM pg_temp.expect('any member', pg_temp.challenge('a2', 'b'), 'sent');
  PERFORM pg_temp.expect('again', pg_temp.challenge('a3', 'b'), 'sent');
  PERFORM pg_temp.expect('second', pg_temp.challenge('a1', 'c'), 'sent');
  PERFORM pg_temp.expect('third', pg_temp.challenge('a1', 'd'), 'sent');
  PERFORM pg_temp.expect('limit', pg_temp.challenge('a1', 'e'), 'limit');
  PERFORM pg_temp.expect('list of the challenger', pg_temp.list('a1'), 'b!, c!, d!, e');
  PERFORM pg_temp.expect('the challenger is not on the list', pg_temp.list('b1'), 'c, d, e');
  PERFORM pg_temp.expect('received', right(pg_temp.read('b3') #>> '{received,0,name}', 1), 'a');
  PERFORM pg_temp.expect('events', pg_temp.events('b4'), 'challenged a');
  PERFORM pg_temp.expect('no event for the own team', pg_temp.events('a3'), NULL);
  PERFORM pg_temp.expect('the challenger is not named', pg_temp.news('b1'), 'received a');

  PERFORM pg_temp.expect('of another team', pg_temp.answer('c1', 'a', 'b', true), 'invalid');
  PERFORM pg_temp.expect('of the own challenge', pg_temp.answer('a1', 'a', 'b', true), 'invalid');
  PERFORM pg_temp.expect('declined', pg_temp.answer('b2', 'a', 'b', false), 'declined');
  PERFORM pg_temp.expect('answered twice', pg_temp.answer('b2', 'a', 'b', true), 'invalid');
  PERFORM pg_temp.expect('gone from the list', pg_temp.list('a1'), 'c!, d!, e');
  PERFORM pg_temp.expect('not again', pg_temp.challenge('a1', 'b'), 'unavailable');
  PERFORM pg_temp.expect('a place is free', pg_temp.challenge('a1', 'e'), 'sent');

  -- c accepts a: every other open challenge of the two ends.
  PERFORM pg_temp.expect('c and d', pg_temp.challenge('c1', 'd'), 'sent');
  PERFORM pg_temp.expect('accepted', pg_temp.answer('c3', 'a', 'c', true), 'accepted');
  PERFORM pg_temp.expect('left', (SELECT count(*)::text FROM public.team_challenges), '2');
  PERFORM pg_temp.expect('opponent of a', right(pg_temp.read('a1') #>> '{opponent,name}', 1), 'c');
  PERFORM pg_temp.expect('opponent of c', right(pg_temp.read('c1') #>> '{opponent,name}', 1), 'a');
  PERFORM pg_temp.expect('nothing to choose', pg_temp.list('a1'), '');
  PERFORM pg_temp.expect('not for others', pg_temp.list('b1'), 'd, e');
  PERFORM pg_temp.expect('has an opponent', pg_temp.challenge('a1', 'e'), 'has_opponent');
  PERFORM pg_temp.expect('it has an opponent', pg_temp.challenge('e1', 'a'), 'unavailable');
  PERFORM pg_temp.expect('chat of a', pg_temp.news('a1'), 'sent a2 b, sent a1 c, sent a1 d, sent a1 e, agreed c');
  PERFORM pg_temp.expect('chat of c', pg_temp.news('c1'), 'received a, sent c1 d, accepted c3 a');
  PERFORM pg_temp.expect('chat of b', pg_temp.news('b1'), 'received a, declined b2 a');
  PERFORM pg_temp.expect('events of a', pg_temp.events('a3'), 'challenge_agreed c');

  -- Both want it: the second challenge is the answer.
  PERFORM pg_temp.expect('d and e', pg_temp.challenge('d1', 'e'), 'sent');
  PERFORM pg_temp.expect('e and d', pg_temp.challenge('e1', 'd'), 'accepted');
END $$;

-- ---------------------------------------------------------------------------
-- The round
-- ---------------------------------------------------------------------------
CREATE FUNCTION pg_temp.open_round(p_week date) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v_id uuid;
BEGIN
  INSERT INTO public.team_rounds (week, postponed_wait_hours) VALUES (p_week, 48) RETURNING id INTO v_id;
  PERFORM public.pair_teams(v_id);
  RETURN (SELECT string_agg(teams, ', ' ORDER BY teams) FROM (
    SELECT string_agg(right(t.name, 1), '-' ORDER BY t.name) AS teams
      FROM public.team_match_sides s JOIN public.teams t ON t.id = s.team_id
     WHERE s.round_id = v_id AND t.name LIKE 'Rival _' GROUP BY s.match_id) m);
END $$;
DO $$
DECLARE v_monday date := date_trunc('week', now() AT TIME ZONE 'Europe/Budapest')::date;
BEGIN
  -- Nobody else to pair b with.
  UPDATE public.team_members SET joined_at = now() - interval '60 days'
   WHERE team_id NOT IN (SELECT id FROM public.teams WHERE name LIKE 'Rival _');
  PERFORM pg_temp.expect('as agreed', pg_temp.open_round(v_monday + 700), 'a-c, b, d-e, f');
  PERFORM pg_temp.expect('the next one starts again', (SELECT count(*)::text FROM public.team_challenges), '0');
  PERFORM pg_temp.expect('b can be challenged again', pg_temp.challenge('a1', 'b'), 'sent');

  -- One member left: the agreement does not hold.
  PERFORM pg_temp.answer('b1', 'a', 'b', true);
  PERFORM pg_temp.run('a3', 'public.leave_team()');
  PERFORM pg_temp.expect('too small by then', strpos(pg_temp.open_round(v_monday + 707), 'a-')::text, '0');

  -- The other team ended.
  PERFORM pg_temp.challenge('b1', 'c');
  PERFORM pg_temp.answer('c1', 'b', 'c', true);
  PERFORM pg_temp.run('c' || i, 'public.leave_team()') FROM generate_series(1, 3) i;
  PERFORM pg_temp.expect('free again', pg_temp.list('b1'), 'd, e');
  PERFORM pg_temp.expect('no opponent', pg_temp.read('b1') ->> 'opponent', NULL);

  -- Switched off: paired as before.
  PERFORM pg_temp.challenge('b1', 'd');
  PERFORM pg_temp.answer('d1', 'b', 'd', true);
  UPDATE public.app_settings SET value = 0 WHERE key = 'team_challenges_enabled';
  PERFORM pg_temp.open_round(v_monday + 714);
  PERFORM pg_temp.expect('emptied', (SELECT count(*)::text FROM public.team_challenges), '0');

  DELETE FROM public.team_rounds WHERE week = v_monday;
  PERFORM pg_temp.expect('Monday', public.next_team_round_at((v_monday + time '12:00') AT TIME ZONE 'Europe/Budapest')::text,
                         ((v_monday + 1 + time '10:00') AT TIME ZONE 'Europe/Budapest')::text);
  PERFORM pg_temp.expect('waits for matches', public.next_team_round_at((v_monday + 2 + time '12:00') AT TIME ZONE 'Europe/Budapest')::text, NULL);
  INSERT INTO public.team_rounds (week, postponed_wait_hours) VALUES (v_monday, 48);
  PERFORM pg_temp.expect('next week', public.next_team_round_at((v_monday + 2 + time '12:00') AT TIME ZONE 'Europe/Budapest')::text,
                         ((v_monday + 8 + time '10:00') AT TIME ZONE 'Europe/Budapest')::text);
END $$;

ROLLBACK;
\echo 'team challenges checks passed'
