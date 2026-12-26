\echo 'match feed checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

-- a is a friend of b and c; d is nobody's friend; e to n only fill the numbers.
INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('fe000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'feed_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c', 'd', 'e', 'f', '0', '1', '2', '3', '4', '5']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('fe000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;

INSERT INTO public.friends (user_id, friend_id, status) VALUES
  (pg_temp.uid('a'), pg_temp.uid('b'), 'accepted'),
  (pg_temp.uid('c'), pg_temp.uid('a'), 'accepted'),
  (pg_temp.uid('d'), pg_temp.uid('a'), 'pending');

INSERT INTO public.leagues (id, name) VALUES (-1, 'Feed test league');
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
SELECT -i, -1, 2026, now() + interval '2 hours', 'NS', 'Home ' || i, 'Away ' || i
  FROM generate_series(1, 6) AS i;
INSERT INTO public.odds (fixture_id, bookmaker_id, home, draw, away, updated_at)
SELECT -i, 7, 2, 3.5, 4, now() FROM generate_series(1, 6) AS i;

-- A ticket with tips like "h1 d2", submitted p_ago ago.
CREATE FUNCTION pg_temp.ticket(p_key text, p_tips text, p_ago interval DEFAULT '0') RETURNS void
  LANGUAGE plpgsql AS $$
DECLARE
  v_id uuid;
BEGIN
  INSERT INTO public.tickets (user_id, request_id, stake, total_odds, potential_payout,
                              payout_max, postponed_wait_hours, created_at)
  VALUES (pg_temp.uid(p_key), gen_random_uuid(), 77, 2, 154, 100000, 48, now() - p_ago)
  RETURNING id INTO v_id;
  INSERT INTO public.ticket_tips (ticket_id, fixture_id, outcome, odds, original_kickoff_at)
  SELECT v_id, f.id,
         CASE left(t, 1) WHEN 'h' THEN 'home' WHEN 'd' THEN 'draw' ELSE 'away' END, 2, f.kickoff_at
    FROM string_to_table(p_tips, ' ') AS t
    JOIN public.fixtures f ON f.id = -right(t, 1)::integer;
END $$;

-- Runs an expression as a signed-in user.
CREATE FUNCTION pg_temp.run(p_key text, p_sql text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE
  v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT to_jsonb(' || p_sql || ')' INTO v_answer;
  RESET ROLE;
  RETURN v_answer;
END $$;
CREATE FUNCTION pg_temp.feed(p_key text) RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, 'public.get_match_feed()');
$$;
CREATE FUNCTION pg_temp.card(p_key text, p_match integer) RETURNS jsonb LANGUAGE sql AS $$
  SELECT c FROM jsonb_array_elements(pg_temp.feed(p_key)) AS c WHERE (c ->> 'fixture_id')::integer = -p_match;
$$;
-- "b:home c:away,home"
CREATE FUNCTION pg_temp.friends(p_key text, p_match integer) RETURNS text LANGUAGE sql AS $$
  SELECT string_agg(right(f ->> 'nickname', 1) || ':' ||
                    (SELECT string_agg(o, ',') FROM jsonb_array_elements_text(f -> 'outcomes') AS o), ' ')
    FROM jsonb_array_elements(pg_temp.card(p_key, p_match) -> 'friends') AS f;
$$;
CREATE FUNCTION pg_temp.react(p_key text, p_match integer, p_tipper text, p_reaction text) RETURNS jsonb
  LANGUAGE sql AS $$
  SELECT pg_temp.run(p_key, format('public.react_to_tip(%s, %L, %L)', -p_match, pg_temp.uid(p_tipper), p_reaction));
$$;
CREATE FUNCTION pg_temp.play(p_match integer, p_status text, p_home integer DEFAULT NULL,
                             p_away integer DEFAULT NULL, p_ago interval DEFAULT '1 minute')
  RETURNS void LANGUAGE sql AS $$
  UPDATE public.fixtures SET status = p_status, home_goals = p_home, away_goals = p_away,
         kickoff_at = now() - p_ago WHERE id = -p_match;
$$;
CREATE FUNCTION pg_temp.expect(p_what text, p_got anyelement, p_wanted anyelement) RETURNS void
  LANGUAGE plpgsql AS $$
BEGIN
  IF p_got IS DISTINCT FROM p_wanted THEN
    RAISE EXCEPTION '%: got %, expected %', p_what, p_got, p_wanted;
  END IF;
END $$;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_role text;
  v_function text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated', 'service_role'] LOOP
    IF has_table_privilege(v_role, 'public.tip_reactions', 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE')
       OR has_any_column_privilege(v_role, 'public.tip_reactions', 'SELECT') THEN
      RAISE EXCEPTION '% can access tip_reactions', v_role;
    END IF;
    FOREACH v_function IN ARRAY ARRAY[
      'feed_since()', 'tips_revealed(public.fixtures)', 'friends_sharing_tips(uuid)',
      'tip_reaction_counts(bigint, uuid)', 'tip_shares(bigint, timestamptz)'
    ] LOOP
      IF has_function_privilege(v_role, 'public.' || v_function, 'EXECUTE') THEN
        RAISE EXCEPTION '% can call %', v_role, v_function;
      END IF;
    END LOOP;
  END LOOP;
  FOREACH v_function IN ARRAY ARRAY[
    'get_match_feed(integer)', 'react_to_tip(bigint, uuid, text)', 'get_tips_shared()', 'set_tips_shared(boolean)'
  ] LOOP
    IF has_function_privilege('anon', 'public.' || v_function, 'EXECUTE') THEN
      RAISE EXCEPTION 'anon can call %', v_function;
    END IF;
  END LOOP;
END;
$$;

-- ---------------------------------------------------------------------------
-- Off at first, and nothing from before it was switched on
-- ---------------------------------------------------------------------------
DO $$
BEGIN
  PERFORM pg_temp.expect('off by default', public.app_setting('feed_enabled'), 0);
  PERFORM pg_temp.ticket('b', 'h1', '1 hour');
  PERFORM pg_temp.play(1, 'NS');
  PERFORM pg_temp.expect('feed while off', pg_temp.feed('a'), '[]'::jsonb);
  PERFORM pg_temp.expect('reaction while off', pg_temp.react('a', 1, 'b', 'clap'), 'false'::jsonb);

  UPDATE public.app_settings SET value = 1 WHERE key = 'feed_enabled';
  PERFORM pg_temp.expect('tip from before', pg_temp.feed('a'), '[]'::jsonb);
  PERFORM pg_temp.expect('own tip from before', pg_temp.card('b', 1) -> 'my_outcomes', '["home"]'::jsonb);
END;
$$;

-- ---------------------------------------------------------------------------
-- Before and after the kickoff
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_card jsonb;
BEGIN
  PERFORM pg_temp.ticket('a', 'd2 h3');
  PERFORM pg_temp.ticket('b', 'h2 a4');
  PERFORM pg_temp.ticket('b', 'h2');
  PERFORM pg_temp.ticket('b', 'd2');
  PERFORM pg_temp.ticket('c', 'a2');
  PERFORM pg_temp.ticket('d', 'a2');

  v_card := pg_temp.card('a', 2);
  PERFORM pg_temp.expect('count before', v_card -> 'friend_count', '2'::jsonb);
  PERFORM pg_temp.expect('friends before', v_card -> 'friends', '[]'::jsonb);
  PERFORM pg_temp.expect('revealed before', v_card -> 'revealed', 'false'::jsonb);
  IF v_card::text LIKE '%feed_test_%' OR v_card::text LIKE '%fe000000%' THEN
    RAISE EXCEPTION 'the card names a friend before the kickoff: %', v_card;
  END IF;
  PERFORM pg_temp.expect('only own tip before', pg_temp.card('a', 3), NULL::jsonb);

  PERFORM pg_temp.play(2, 'NS');
  PERFORM pg_temp.expect('friends after', pg_temp.friends('a', 2), 'b:draw,home c:away');
  PERFORM pg_temp.expect('seen by b', pg_temp.friends('b', 2), 'a:draw');
  PERFORM pg_temp.expect('stranger', pg_temp.friends('d', 2), NULL::text);
  -- The other match of the same ticket has not started.
  PERFORM pg_temp.expect('later match', pg_temp.card('a', 4) -> 'friends', '[]'::jsonb);
  -- Nothing about the ticket itself. The times could hold the same digits.
  v_card := pg_temp.card('a', 2) - 'kickoff_at' - 'betting_closes_at';
  IF v_card::text ~ 'stake|payout|ticket|154|77' THEN
    RAISE EXCEPTION 'the card tells about the ticket: %', v_card;
  END IF;

  -- Result only at the end; goals underway are not shown.
  PERFORM pg_temp.play(2, '2H', 1, 0);
  PERFORM pg_temp.expect('goals underway', pg_temp.card('a', 2) -> 'home_goals', 'null'::jsonb);
  PERFORM pg_temp.play(2, 'FT', 2, 1);
  PERFORM pg_temp.expect('result', pg_temp.card('a', 2) ->> 'result', 'home');

  -- Postponed after the planned kickoff: hidden again.
  PERFORM pg_temp.play(2, 'PST');
  PERFORM pg_temp.expect('postponed', pg_temp.card('a', 2), NULL::jsonb);
  UPDATE public.fixtures SET status = 'NS', kickoff_at = now() + interval '3 hours' WHERE id = -2;
  PERFORM pg_temp.expect('new kickoff', pg_temp.card('a', 2) -> 'friends', '[]'::jsonb);

  -- The day after is the last one, Hungarian time.
  UPDATE public.fixtures SET status = 'FT', home_goals = 1, away_goals = 1,
    kickoff_at = ((now() AT TIME ZONE 'Europe/Budapest')::date - 1)::timestamp AT TIME ZONE 'Europe/Budapest'
   WHERE id = -2;
  PERFORM pg_temp.expect('yesterday', pg_temp.card('a', 2) ->> 'result', 'draw');
  UPDATE public.fixtures SET kickoff_at = kickoff_at - interval '1 second' WHERE id = -2;
  PERFORM pg_temp.expect('two days ago', pg_temp.card('a', 2), NULL::jsonb);

  -- Friends first, then the closest to now.
  PERFORM pg_temp.play(2, 'FT', 2, 1, '3 hours');
  PERFORM pg_temp.play(3, '1H', NULL, NULL, '10 minutes');
  PERFORM pg_temp.expect('order',
    (SELECT string_agg(c ->> 'fixture_id', ' ' ORDER BY n)
       FROM jsonb_array_elements(pg_temp.feed('a')) WITH ORDINALITY AS x(c, n)), '-4 -2 -3');
END;
$$;

-- ---------------------------------------------------------------------------
-- The switch, reactions, the end of a friendship
-- ---------------------------------------------------------------------------
CREATE FUNCTION pg_temp.notices(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT string_agg(amount::text, ',') FROM public.user_events
   WHERE user_id = pg_temp.uid(p_key) AND type = 'tip_reactions';
$$;
DO $$
DECLARE
  v_friend jsonb;
BEGIN
  PERFORM pg_temp.expect('shared by default', pg_temp.run('b', 'public.get_tips_shared()'), 'true'::jsonb);
  PERFORM pg_temp.run('b', 'public.set_tips_shared(false)::text');
  PERFORM pg_temp.expect('switched off', pg_temp.friends('a', 2), 'c:away');
  PERFORM pg_temp.expect('count switched off', pg_temp.card('a', 4), NULL::jsonb);
  PERFORM pg_temp.expect('reaction switched off', pg_temp.react('a', 2, 'b', 'clap'), 'false'::jsonb);
  PERFORM pg_temp.expect('b still sees a', pg_temp.friends('b', 2), 'a:draw');
  PERFORM pg_temp.run('b', 'public.set_tips_shared(true)::text');

  PERFORM pg_temp.expect('own tip', pg_temp.react('a', 2, 'a', 'clap'), 'false'::jsonb);
  PERFORM pg_temp.expect('stranger''s tip', pg_temp.react('a', 2, 'd', 'clap'), 'false'::jsonb);
  PERFORM pg_temp.expect('before kickoff', pg_temp.react('a', 4, 'b', 'clap'), 'false'::jsonb);
  PERFORM pg_temp.expect('no tip', pg_temp.react('a', 3, 'b', 'clap'), 'false'::jsonb);
  BEGIN
    PERFORM pg_temp.react('a', 2, 'b', 'rude');
    RAISE EXCEPTION 'unknown reaction accepted' USING ERRCODE = 'ZZ001';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  PERFORM pg_temp.expect('no notice yet', pg_temp.notices('b'), NULL::text);

  PERFORM pg_temp.expect('reaction', pg_temp.react('a', 2, 'b', 'clap'), 'true'::jsonb);
  PERFORM pg_temp.react('a', 2, 'b', 'fire');
  v_friend := pg_temp.card('a', 2) #> '{friends,0}';
  PERFORM pg_temp.expect('counts', v_friend -> 'reactions', '{"fire": 1}'::jsonb);
  PERFORM pg_temp.expect('mine', v_friend ->> 'my_reaction', 'fire');
  PERFORM pg_temp.expect('seen by the tipper', pg_temp.card('b', 2) -> 'my_reactions', '{"fire": 1}'::jsonb);
  PERFORM pg_temp.expect('one notice', pg_temp.notices('b'), '1');

  INSERT INTO public.friends (user_id, friend_id, status)
  VALUES (pg_temp.uid('b'), pg_temp.uid('c'), 'accepted');
  PERFORM pg_temp.react('c', 2, 'b', 'clap');
  PERFORM pg_temp.expect('same notice', pg_temp.notices('b'), '2');
  PERFORM pg_temp.react('c', 2, 'b', NULL);
  PERFORM pg_temp.expect('taken back', pg_temp.notices('b'), '1');

  PERFORM pg_temp.react('b', 2, 'a', 'sweat');
  PERFORM pg_temp.run('b', format('public.block_user(%L)::text', pg_temp.uid('a')));
  PERFORM pg_temp.expect('blocked', pg_temp.friends('a', 2), 'c:away');
  PERFORM pg_temp.expect('blocked, other way', pg_temp.friends('b', 2), 'c:away');
  PERFORM pg_temp.expect('reactions of a blocked pair', (SELECT count(*) FROM public.tip_reactions), 0::bigint);
END;
$$;

-- ---------------------------------------------------------------------------
-- All players, only without friends and only from enough of them
-- ---------------------------------------------------------------------------
DO $$
BEGIN
  PERFORM pg_temp.ticket(key, 'h5')
     FROM unnest(ARRAY['d', 'e', 'f', '0', '1', '2']) AS key;
  PERFORM pg_temp.ticket(key, 'a5')
     FROM unnest(ARRAY['3', '4', '5']) AS key;
  PERFORM pg_temp.play(5, '1H');
  PERFORM pg_temp.expect('nine players', pg_temp.card('d', 5) -> 'community', 'null'::jsonb);
  PERFORM pg_temp.ticket('c', 'a5');
  PERFORM pg_temp.expect('ten players', pg_temp.card('d', 5) -> 'community',
                         '{"home": 60, "draw": 0, "away": 40}'::jsonb);
  PERFORM pg_temp.expect('with a friend', pg_temp.card('b', 5) -> 'community', 'null'::jsonb);
  PERFORM pg_temp.run('5', 'public.set_tips_shared(false)::text');
  PERFORM pg_temp.expect('one left', pg_temp.card('d', 5) -> 'community', 'null'::jsonb);
END;
$$;

ROLLBACK;

\echo 'match feed checks passed'
