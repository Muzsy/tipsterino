\echo 'challenges checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('d5000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'duel_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('d5000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;

INSERT INTO public.friends (user_id, friend_id, status) VALUES
  (pg_temp.uid('a'), pg_temp.uid('b'), 'accepted'),
  (pg_temp.uid('c'), pg_temp.uid('a'), 'accepted'),
  (pg_temp.uid('b'), pg_temp.uid('c'), 'pending');

-- Odds: home 2.00, draw 3.50, away 4.00.
INSERT INTO public.leagues (id, name) VALUES (-1, 'Challenge test league');
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
SELECT -i, -1, 2026, now() + interval '1 day', 'NS', 'Home ' || i, 'Away ' || i
  FROM generate_series(1, 6) AS i;
INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at)
SELECT -i, 7, 2, 3.5, 4, now() - interval '6 days' FROM generate_series(1, 6) AS i;

-- "h1 d2 a3": home on match 1, draw on 2, away on 3.
CREATE FUNCTION pg_temp.tips(p_text text) RETURNS jsonb LANGUAGE sql AS $$
  SELECT coalesce(jsonb_agg(jsonb_build_object(
           'fixture_id', -right(t, 1)::integer,
           'outcome', CASE left(t, 1) WHEN 'h' THEN 'home' WHEN 'd' THEN 'draw' ELSE 'away' END)), '[]')
    FROM string_to_table(p_text, ' ') AS t;
$$;

-- Runs an expression as a signed-in user.
CREATE FUNCTION pg_temp.run(p_key text, p_sql text, p_id uuid DEFAULT NULL, p_tips text DEFAULT '')
  RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE
  v_answer jsonb;
  v_tips jsonb := pg_temp.tips(p_tips);
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT to_jsonb(' || p_sql || ')' INTO v_answer USING p_id, v_tips;
  RESET ROLE;
  RETURN v_answer;
END $$;

CREATE FUNCTION pg_temp.challenge(p_from text, p_to text, p_tips text) RETURNS jsonb
  LANGUAGE sql AS $$
  SELECT pg_temp.run(p_from, 'public.create_challenge(gen_random_uuid(), $1, $2)', pg_temp.uid(p_to), p_tips);
$$;
CREATE FUNCTION pg_temp.answer(p_key text, p_id uuid, p_tips text) RETURNS jsonb
  LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, 'public.submit_challenge_tips($1, $2)', p_id, p_tips);
$$;
CREATE FUNCTION pg_temp.read(p_key text, p_id uuid) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, 'public.get_challenge($1)', p_id);
$$;
CREATE FUNCTION pg_temp.events(p_key text, p_id uuid) RETURNS text LANGUAGE sql AS $$
  SELECT string_agg(code || coalesce(' ' || amount, ''), ', ' ORDER BY code) FROM public.user_events
   WHERE user_id = pg_temp.uid(p_key) AND type = 'challenge' AND payload ->> 'challenge_id' = p_id::text;
$$;

-- Time passes: the match kicked off p_ago ago, after every tip.
CREATE FUNCTION pg_temp.play(p_match integer, p_status text, p_home integer, p_away integer,
                             p_ago interval DEFAULT interval '3 hours') RETURNS void LANGUAGE sql AS $$
  UPDATE public.fixtures
     SET status = p_status, home_goals = p_home, away_goals = p_away,
         kickoff_at = now() - p_ago, synced_at = now() WHERE id = -p_match;
  UPDATE public.challenge_fixtures SET original_kickoff_at = now() - p_ago WHERE fixture_id = -p_match;
  UPDATE public.challenge_tips SET submitted_at = now() - p_ago - interval '1 hour' WHERE fixture_id = -p_match;
$$;
CREATE FUNCTION pg_temp.reset() RETURNS void LANGUAGE sql AS $$
  DELETE FROM public.challenges;
  UPDATE public.fixtures SET status = 'NS', home_goals = NULL, away_goals = NULL,
    kickoff_at = now() + interval '1 day', synced_at = now() WHERE league_id = -1;
$$;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_role text;
  v_object text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    FOREACH v_object IN ARRAY ARRAY['challenges', 'challenge_participants', 'challenge_fixtures',
                                    'challenge_tips', 'awaited_matches'] LOOP
      IF has_table_privilege(v_role, 'public.' || v_object, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE')
         OR has_any_column_privilege(v_role, 'public.' || v_object, 'SELECT') THEN
        RAISE EXCEPTION '% can access %', v_role, v_object;
      END IF;
    END LOOP;
    FOREACH v_object IN ARRAY ARRAY[
      'challenge_to_json(public.challenges, uuid)', 'challenge_points(uuid, smallint)',
      'challenge_closes_at(uuid)', 'settle_challenges()', 'check_challenge_tips(jsonb)',
      'add_challenge_event(uuid, text, uuid, integer)',
      'match_result(public.fixtures, timestamptz, timestamptz)'
    ] LOOP
      IF has_function_privilege(v_role, 'public.' || v_object, 'EXECUTE') THEN
        RAISE EXCEPTION '% can call %', v_role, v_object;
      END IF;
    END LOOP;
  END LOOP;
  FOREACH v_object IN ARRAY ARRAY[
    'get_challenge(uuid)', 'list_challenges(boolean, integer, timestamptz, uuid)',
    'create_challenge(uuid, uuid, jsonb)', 'submit_challenge_tips(uuid, jsonb)', 'decline_challenge(uuid)'
  ] LOOP
    IF has_function_privilege('anon', 'public.' || v_object, 'EXECUTE') THEN
      RAISE EXCEPTION 'anon can call %', v_object;
    END IF;
  END LOOP;
  IF NOT EXISTS (SELECT 1 FROM cron.job WHERE active AND jobname = 'settle-challenges') THEN
    RAISE EXCEPTION 'the scheduled job is missing';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Refusals
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_case record;
  v_answer jsonb;
BEGIN
  UPDATE public.fixtures SET kickoff_at = now() + interval '2 minutes' WHERE id = -5;
  UPDATE public.odds SET synced_at = now() - interval '6 hours' WHERE fixture_id = -6;
  FOR v_case IN SELECT * FROM (VALUES
    ('a', 'b', 'h1 h2', '{"reason": "wrong_match_count", "min": 3, "max": 5}'),
    ('a', 'b', 'h1 h2 h3 h4 h5 h6', '{"reason": "wrong_match_count"}'),
    ('a', 'b', 'h1 h2 d2', '{"reason": "duplicate_fixture"}'),
    ('b', 'c', 'h1 h2 h3', '{"reason": "not_friends"}'),
    ('a', 'a', 'h1 h2 h3', '{"reason": "not_friends"}'),
    ('a', 'b', 'h1 h2 h3 h5', '{"reason": "matches_unavailable", "fixture_ids": [-5]}'),
    ('a', 'b', 'h1 h2 h6 h9', '{"reason": "matches_unavailable", "fixture_ids": [-6, -9]}')
  ) AS c(who, target, tips, expected) LOOP
    v_answer := pg_temp.challenge(v_case.who, v_case.target, v_case.tips);
    IF v_answer @> v_case.expected::jsonb IS NOT TRUE OR v_answer ->> 'status' <> 'rejected' THEN
      RAISE EXCEPTION '% to % with %: %', v_case.who, v_case.target, v_case.tips, v_answer;
    END IF;
  END LOOP;
  IF EXISTS (SELECT 1 FROM public.challenges) THEN
    RAISE EXCEPTION 'a refused challenge was stored';
  END IF;

  FOR v_case IN SELECT * FROM (VALUES
    ('{}'), ('[1]'), ('[{"fixture_id": -1, "outcome": "x"}]'),
    ('[{"fixture_id": "1", "outcome": "home"}]'),
    ('[{"fixture_id": -1, "outcome": "home", "odds": 99}]')
  ) AS c(tips) LOOP
    BEGIN
      PERFORM public.check_challenge_tips(v_case.tips::jsonb);
      RAISE EXCEPTION 'forged tips are accepted: %', v_case.tips USING ERRCODE = 'ZZ001';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
  END LOOP;

  -- What b declines gives the place back, but after two of them b has peace for the day.
  FOR i IN 1..2 LOOP
    v_answer := pg_temp.challenge('a', 'b', 'h1 h2 h3');
    IF v_answer ->> 'status' <> 'created' THEN
      RAISE EXCEPTION 'challenge % was refused: %', i, v_answer;
    END IF;
    IF pg_temp.run('a', 'to_jsonb(public.get_friends_declined_today())') <> '[]' THEN
      RAISE EXCEPTION 'b cannot be challenged before decline %', i;
    END IF;
    PERFORM pg_temp.run('b', 'public.decline_challenge($1)', (v_answer #>> '{challenge,id}')::uuid);
  END LOOP;
  IF pg_temp.run('a', 'to_jsonb(public.get_friends_declined_today())')
       <> (SELECT jsonb_build_array(p.user_id) FROM public.challenge_participants p
            WHERE p.challenge_id = (v_answer #>> '{challenge,id}')::uuid AND p.side = 2)
     OR pg_temp.run('b', 'to_jsonb(public.get_friends_declined_today())') <> '[]' THEN
    RAISE EXCEPTION 'wrong friends who declined today';
  END IF;
  v_answer := pg_temp.challenge('a', 'b', 'h1 h2 h3');
  IF v_answer <> '{"status": "rejected", "reason": "declined_today", "limit": 2}' THEN
    RAISE EXCEPTION 'a friend who declined twice is challenged again: %', v_answer;
  END IF;
  -- Two a day, others can still be challenged.
  FOR i IN 1..2 LOOP
    IF pg_temp.run('a', 'to_jsonb(public.get_challenges_left())') <> to_jsonb(3 - i) THEN
      RAISE EXCEPTION 'wrong number of challenges left before challenge %', i;
    END IF;
    v_answer := pg_temp.challenge('a', 'c', 'h1 h2 h3');
    IF v_answer ->> 'status' <> 'created' THEN
      RAISE EXCEPTION 'challenge % was refused: %', i, v_answer;
    END IF;
  END LOOP;
  v_answer := pg_temp.challenge('a', 'c', 'h1 h2 h3');
  IF v_answer <> '{"status": "rejected", "reason": "too_many_challenges", "limit": 2}' THEN
    RAISE EXCEPTION 'the daily limit does not work: %', v_answer;
  END IF;
  -- The invited one still has both, and yesterday does not count.
  IF pg_temp.run('b', 'to_jsonb(public.get_challenges_left())') <> '2' THEN
    RAISE EXCEPTION 'invitations count in the limit of the invited';
  END IF;
  UPDATE public.challenges SET created_at = now() - interval '1 day';
  IF pg_temp.run('a', 'to_jsonb(public.get_challenges_left())') <> '2' THEN
    RAISE EXCEPTION 'yesterday counts in the limit of today';
  END IF;
  IF pg_temp.run('a', 'to_jsonb(public.get_friends_declined_today())') <> '[]' THEN
    RAISE EXCEPTION 'what was declined yesterday counts today';
  END IF;
  PERFORM pg_temp.reset();
END;
$$;

-- ---------------------------------------------------------------------------
-- The whole way of a challenge, and what the other side sees of it
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_request uuid := gen_random_uuid();
  v_id uuid;
  v_answer jsonb;
  v_reader text;
BEGIN
  v_answer := pg_temp.run('a', format('public.create_challenge(%L, $1, $2)', v_request), pg_temp.uid('b'), 'h1 d2 a3 h4');
  v_id := (v_answer #>> '{challenge,id}')::uuid;
  IF v_answer @> '{"status": "created", "challenge": {"status": "invited", "is_challenger": true,
        "result": null, "my_points": 0, "opponent": {"nickname": "duel_test_b"},
        "matches": [{"my_outcome": "home", "their_outcome": null, "odds_home": 2.00}]}}' IS NOT TRUE THEN
    RAISE EXCEPTION 'wrong new challenge: %', v_answer;
  END IF;
  -- The same request again: the same challenge, one invitation.
  v_answer := pg_temp.run('a', format('public.create_challenge(%L, $1, $2)', v_request), pg_temp.uid('b'), 'h1 d2 a3 h4');
  IF v_answer #>> '{challenge,id}' <> v_id::text OR pg_temp.events('b', v_id) <> 'invited' THEN
    RAISE EXCEPTION 'a repeated request created another challenge';
  END IF;

  -- Strangers find nothing.
  IF pg_temp.read('c', v_id) <> 'null' OR pg_temp.answer('c', v_id, 'h1 h2 h3 h4') ->> 'reason' <> 'not_found'
     OR pg_temp.run('c', 'public.decline_challenge($1)', v_id) <> 'false'
     OR pg_temp.run('a', 'public.decline_challenge($1)', v_id) <> 'false' THEN
    RAISE EXCEPTION 'somebody else reached the challenge';
  END IF;

  -- No answer of the server contains a tip of the other side.
  IF jsonb_path_exists(pg_temp.read('b', v_id), '$.matches[*].their_outcome ? (@ != null)') THEN
    RAISE EXCEPTION 'the tips are visible before the answer';
  END IF;
  BEGIN
    PERFORM pg_temp.answer('b', v_id, 'h1 h2 h3');
    RAISE EXCEPTION 'incomplete tips are accepted' USING ERRCODE = 'ZZ001';
  EXCEPTION WHEN invalid_parameter_value THEN RESET ROLE;
  END;
  v_answer := pg_temp.answer('b', v_id, 'a1 a2 a3 a4');
  IF v_answer @> '{"status": "saved", "challenge": {"status": "accepted", "is_challenger": false}}' IS NOT TRUE
     OR pg_temp.events('a', v_id) <> 'accepted' THEN
    RAISE EXCEPTION 'wrong answer to the acceptance: %', v_answer;
  END IF;
  IF pg_temp.run('b', 'public.decline_challenge($1)', v_id) <> 'false' THEN
    RAISE EXCEPTION 'an accepted challenge can be declined';
  END IF;
  -- Both may change their mind until the first match closes. No new notice.
  PERFORM pg_temp.answer('b', v_id, 'a1 d2 h3 h4');
  PERFORM pg_temp.answer('a', v_id, 'h1 d2 h3 a4');
  FOREACH v_reader IN ARRAY ARRAY['a', 'b'] LOOP
    IF jsonb_path_exists(pg_temp.read(v_reader, v_id), '$.matches[*].their_outcome ? (@ != null)')
       OR pg_temp.run(v_reader, '(SELECT jsonb_agg(c) FROM public.list_challenges(false) c)')::text
          ~ '"their_outcome": "' THEN
      RAISE EXCEPTION '% sees the other tips before the kickoff', v_reader;
    END IF;
  END LOOP;
  IF pg_temp.events('a', v_id) <> 'accepted' OR pg_temp.events('b', v_id) <> 'invited' THEN
    RAISE EXCEPTION 'a changed tip sent a notice';
  END IF;

  -- The first match closes: nothing can change, but nothing is visible yet.
  UPDATE public.fixtures SET kickoff_at = now() + interval '2 minutes' WHERE id = -1;
  IF pg_temp.answer('b', v_id, 'h1 h2 h3 h4') <> '{"status": "rejected", "reason": "closed"}'
     OR jsonb_path_exists(pg_temp.read('b', v_id), '$.matches[*].their_outcome ? (@ != null)') THEN
    RAISE EXCEPTION 'wrong state between closing and kickoff';
  END IF;
  -- Only the tip on the running match becomes visible.
  PERFORM pg_temp.play(1, '1H', NULL, NULL, interval '0');
  v_answer := pg_temp.read('b', v_id);
  IF jsonb_path_query_array(v_answer, '$.matches[*].their_outcome') <> '["home", null, null, null]' THEN
    RAISE EXCEPTION 'wrong visible tips: %', v_answer -> 'matches';
  END IF;
  -- Moved to a later day: hidden again, but still closed.
  UPDATE public.fixtures SET status = 'PST', kickoff_at = now() + interval '1 day' WHERE id = -1;
  IF pg_temp.answer('b', v_id, 'h1 h2 h3 h4') ->> 'reason' <> 'closed' THEN
    RAISE EXCEPTION 'a postponed match opened the challenge again';
  END IF;

  -- a: 2.00 for match 1 and 3.50 for match 2, b: 3.50. Match 3 is void, 4 a draw.
  PERFORM pg_temp.play(1, 'FT', 1, 0);
  PERFORM pg_temp.play(2, 'AET', 1, 1);
  PERFORM pg_temp.play(3, 'CANC', NULL, NULL);
  IF public.settle_challenges() <> '{"expired": 0, "finished": 0, "failed": 0}' THEN
    RAISE EXCEPTION 'closed too early';
  END IF;
  v_answer := pg_temp.read('a', v_id);
  IF v_answer @> '{"status": "accepted", "my_points": 5.50, "their_points": 3.50}' IS NOT TRUE THEN
    RAISE EXCEPTION 'wrong running points: %', v_answer;
  END IF;
  PERFORM pg_temp.play(4, 'FT', 2, 2);
  IF public.settle_challenges() ->> 'finished' <> '1' THEN
    RAISE EXCEPTION 'the challenge did not close';
  END IF;
  PERFORM public.settle_challenges();
  IF pg_temp.read('a', v_id) @> '{"status": "finished", "result": "won", "my_points": 5.50, "record": {"won": 1, "lost": 0, "draw": 0}}' IS NOT TRUE
     OR pg_temp.read('b', v_id) @> '{"result": "lost", "their_points": 5.50, "record": {"won": 0, "lost": 1, "draw": 0}}' IS NOT TRUE
     OR pg_temp.events('a', v_id) <> 'accepted, won 30' OR pg_temp.events('b', v_id) <> 'invited, lost'
     OR public.total_xp(pg_temp.uid('a')) <> 30 OR public.total_xp(pg_temp.uid('b')) <> 0 THEN
    RAISE EXCEPTION 'wrong end: %', pg_temp.read('a', v_id);
  END IF;
  -- No TippCoin moved.
  IF EXISTS (SELECT 1 FROM public.coins_ledger WHERE user_id IN (pg_temp.uid('a'), pg_temp.uid('b'))) THEN
    RAISE EXCEPTION 'a challenge moved TippCoin';
  END IF;
  -- A corrected result changes nothing.
  UPDATE public.fixtures SET home_goals = 0, away_goals = 1 WHERE id = -1;
  PERFORM public.settle_challenges();
  IF pg_temp.read('a', v_id) ->> 'my_points' <> '5.50'
     OR pg_temp.answer('b', v_id, 'h1 h2 h3 h4') ->> 'reason' <> 'not_open'
     OR (SELECT count(*) FROM public.user_events WHERE payload ->> 'challenge_id' = v_id::text) <> 4 THEN
    RAISE EXCEPTION 'a finished challenge changed';
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Draw, void, expiry, lists, the task
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_id uuid;
  v_open uuid;
  v_task public.tasks;
  v_progress bigint;
BEGIN
  PERFORM pg_temp.reset();
  UPDATE public.app_settings SET value = 100 WHERE key = 'challenges_per_day';
  UPDATE public.odds SET synced_at = now() WHERE fixture_id < 0;

  -- One hit each; b has another one, but that match had started before its tip.
  v_id := (pg_temp.challenge('a', 'b', 'h1 h2 h3') #>> '{challenge,id}')::uuid;
  PERFORM pg_temp.answer('b', v_id, 'h1 h2 a3');
  PERFORM pg_temp.play(1, 'FT', 1, 0);
  PERFORM pg_temp.play(2, 'FT', 0, 1);
  PERFORM pg_temp.play(3, 'FT', 0, 1);
  UPDATE public.challenge_tips SET submitted_at = now() - interval '1 hour'
   WHERE fixture_id = -3 AND user_id = pg_temp.uid('b');
  PERFORM public.settle_challenges();
  IF pg_temp.read('b', v_id) @> '{"result": "draw", "my_points": 2.00, "their_points": 2.00, "record": {"draw": 1}}' IS NOT TRUE
     OR pg_temp.events('b', v_id) <> 'draw, invited' OR public.total_xp(pg_temp.uid('b')) <> 0 THEN
    RAISE EXCEPTION 'wrong draw: %', pg_temp.read('b', v_id);
  END IF;

  -- Postponed for longer than the wait: void, asked about and reported meanwhile.
  UPDATE public.fixtures SET status = 'NS', kickoff_at = now() + interval '1 day' WHERE id < 0;
  v_id := (pg_temp.challenge('a', 'b', 'h4 h5 h6') #>> '{challenge,id}')::uuid;
  PERFORM pg_temp.play(4, 'PST', NULL, NULL, interval '47 hours');
  IF EXISTS (SELECT 1 FROM public.awaited_matches WHERE fixture_id = -4) THEN
    RAISE EXCEPTION 'an unanswered challenge asks for results';
  END IF;
  UPDATE public.challenges SET status = 'accepted' WHERE id = v_id;
  PERFORM pg_temp.play(5, 'CANC', NULL, NULL);
  PERFORM pg_temp.play(6, 'CANC', NULL, NULL);
  UPDATE public.fixtures SET synced_at = now() - interval '4 hours' WHERE id = -4;
  IF NOT EXISTS (SELECT 1 FROM public.fixtures_due_for_result() AS id WHERE id = -4) THEN
    RAISE EXCEPTION 'the result of a challenge is not asked for';
  END IF;
  PERFORM public.settle_challenges();
  IF pg_temp.read('a', v_id) ->> 'status' <> 'accepted' THEN
    RAISE EXCEPTION 'the challenge did not wait for the postponed match';
  END IF;
  PERFORM pg_temp.play(4, 'PST', NULL, NULL, interval '50 hours');
  PERFORM public.update_settlement_alerts();
  IF NOT EXISTS (SELECT 1 FROM public.settlement_alerts WHERE fixture_id = -4) THEN
    RAISE EXCEPTION 'a stuck challenge raises no alert';
  END IF;
  PERFORM public.settle_challenges();
  IF pg_temp.read('a', v_id) @> '{"result": "draw", "my_points": 0}' IS NOT TRUE THEN
    RAISE EXCEPTION 'wrong void challenge: %', pg_temp.read('a', v_id);
  END IF;

  -- Without an answer it is over at the closing, also before the scheduled run.
  UPDATE public.fixtures SET status = 'NS', kickoff_at = now() + interval '1 day' WHERE id < 0;
  v_id := (pg_temp.challenge('a', 'c', 'h1 h2 h3') #>> '{challenge,id}')::uuid;
  UPDATE public.fixtures SET kickoff_at = now() + interval '1 minute' WHERE id = -1;
  IF pg_temp.read('c', v_id) ->> 'status' <> 'expired'
     OR pg_temp.answer('c', v_id, 'h1 h2 h3') ->> 'reason' <> 'closed'
     OR pg_temp.run('c', 'public.decline_challenge($1)', v_id) <> 'false' THEN
    RAISE EXCEPTION 'a late invitation can be answered';
  END IF;
  IF public.settle_challenges() ->> 'expired' <> '1' OR pg_temp.events('a', v_id) <> 'expired' THEN
    RAISE EXCEPTION 'the invitation did not expire';
  END IF;

  v_open := (pg_temp.challenge('c', 'a', 'h2 h3 h4') #>> '{challenge,id}')::uuid;
  IF pg_temp.run('a', '(SELECT jsonb_agg(c ->> ''id'') FROM public.list_challenges(false) c)') <> jsonb_build_array(v_open)
     OR pg_temp.run('a', '(SELECT count(*) FROM public.list_challenges(true) c)') <> '3'
     OR pg_temp.run('b', '(SELECT count(*) FROM public.list_challenges(true) c)') <> '2'
     OR pg_temp.run('a', '(SELECT count(*) FROM (SELECT c FROM public.list_challenges(true, 2) c) p,
          LATERAL public.list_challenges(true, 9, (c ->> ''closed_at'')::timestamptz, (c ->> ''id'')::uuid) n)') <> '3' THEN
    RAISE EXCEPTION 'wrong lists';
  END IF;

  -- c started one and never answered the other.
  SELECT * INTO v_task FROM public.tasks WHERE code = 'weekly_challenge';
  SELECT progress INTO v_progress FROM public.task_progress(
    v_task, now() - interval '1 hour', now() + interval '1 hour', pg_temp.uid('c'));
  IF v_progress IS DISTINCT FROM 1 THEN
    RAISE EXCEPTION 'wrong progress of the challenge task: %', v_progress;
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Blocks and deleted accounts
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_open uuid;
  v_running uuid;
  v_done uuid;
BEGIN
  SELECT id INTO v_done FROM public.challenges c WHERE status = 'finished' LIMIT 1;
  v_open := (pg_temp.challenge('a', 'b', 'h2 h3 h4') #>> '{challenge,id}')::uuid;
  v_running := (pg_temp.challenge('b', 'a', 'h2 h3 h4') #>> '{challenge,id}')::uuid;
  PERFORM pg_temp.answer('a', v_running, 'h2 h3 h4');

  PERFORM pg_temp.run('b', 'public.block_user($1)::text', pg_temp.uid('a'));
  IF EXISTS (SELECT 1 FROM public.challenges WHERE id IN (v_open, v_running))
     OR EXISTS (SELECT 1 FROM public.user_events
                 WHERE type = 'challenge' AND payload ->> 'challenge_id' IN (v_open::text, v_running::text)) THEN
    RAISE EXCEPTION 'an open challenge survived the block';
  END IF;
  IF pg_temp.read('a', v_done) <> 'null' OR pg_temp.read('b', v_done) <> 'null'
     OR pg_temp.run('b', '(SELECT count(*) FROM public.list_challenges(true) c)') <> '0'
     OR pg_temp.challenge('a', 'b', 'h2 h3 h4') ->> 'reason' <> 'not_friends' THEN
    RAISE EXCEPTION 'blocked users still see each other';
  END IF;
  -- The challenge with somebody else is not affected.
  IF pg_temp.run('a', '(SELECT count(*) FROM public.list_challenges(false) c)') <> '1' THEN
    RAISE EXCEPTION 'the block deleted another challenge';
  END IF;

  DELETE FROM auth.users WHERE id = pg_temp.uid('a');
  IF EXISTS (SELECT 1 FROM public.challenges) OR EXISTS (SELECT 1 FROM public.challenge_tips)
     OR EXISTS (SELECT 1 FROM public.user_events WHERE type = 'challenge') THEN
    RAISE EXCEPTION 'a challenge survived the deleted account';
  END IF;
END;
$$;

ROLLBACK;

\echo 'challenges checks: PASS'
