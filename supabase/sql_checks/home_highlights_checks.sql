\echo 'home highlights checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('ca000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'card_test_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c', 'd']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('ca000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;

CREATE FUNCTION pg_temp.read_as(p_key text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  v_answer := public.get_home_highlights();
  RESET ROLE;
  RETURN v_answer;
END $$;

-- The kinds in their order.
CREATE FUNCTION pg_temp.kinds(p_key text) RETURNS text[] LANGUAGE sql AS $$
  SELECT array_agg(x ->> 'kind' ORDER BY n)
    FROM jsonb_array_elements(pg_temp.read_as(p_key)) WITH ORDINALITY AS e (x, n);
$$;
CREATE FUNCTION pg_temp.fact(p_key text, p_kind text) RETURNS jsonb LANGUAGE sql AS $$
  SELECT x FROM jsonb_array_elements(pg_temp.read_as(p_key)) AS x WHERE x ->> 'kind' = p_kind;
$$;

INSERT INTO public.leagues (id, name, sort_order) VALUES (-1, 'Card league', 1);
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
SELECT -n, -1, 2026, now() - make_interval(days => 10 - n), 'FT', 'H' || n, 'A' || n
  FROM generate_series(1, 8) n;
INSERT INTO public.fixtures (id, league_id, season, kickoff_at, status, home_team, away_team)
VALUES (-20, -1, 2026, now() + interval '1 day', 'NS', 'H20', 'A20');

-- One ticket with one tip on the home team, decided a day after the kickoff.
CREATE FUNCTION pg_temp.ticket(p_key text, p_fixture bigint, p_status text, p_odds numeric,
                               p_outcome text DEFAULT 'home') RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_id uuid;
BEGIN
  INSERT INTO public.tickets (user_id, request_id, stake, total_odds, potential_payout, payout_max,
                              postponed_wait_hours, status, payout, settled_at)
  SELECT pg_temp.uid(p_key), gen_random_uuid(), 10, p_odds, (10 * p_odds)::integer, 100000, 48, p_status,
         CASE p_status WHEN 'won' THEN (10 * p_odds)::integer WHEN 'lost' THEN 0 WHEN 'refunded' THEN 10 END,
         CASE WHEN p_status <> 'open' THEN f.kickoff_at + interval '1 day' END
    FROM public.fixtures f WHERE f.id = p_fixture
  RETURNING id INTO v_id;
  INSERT INTO public.ticket_tips (ticket_id, fixture_id, outcome, odds, original_kickoff_at, status)
  SELECT v_id, p_fixture, p_outcome, p_odds, f.kickoff_at,
         CASE p_status WHEN 'refunded' THEN 'void' ELSE p_status END
    FROM public.fixtures f WHERE f.id = p_fixture;
END $$;

-- ---------------------------------------------------------------------------
-- Privileges and the switch
-- ---------------------------------------------------------------------------
DO $$
BEGIN
  IF has_function_privilege('anon', 'public.get_home_highlights()', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.decided_tips(uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'too many can call the functions';
  END IF;
  PERFORM pg_temp.ticket('a', -1, 'won', 2);
  IF pg_temp.read_as('a') <> '[]' THEN
    RAISE EXCEPTION 'it must start switched off';
  END IF;
  UPDATE public.app_settings SET value = 1 WHERE key = 'home_highlights_enabled';
  UPDATE public.app_settings SET value = 0
   WHERE key IN ('badges_enabled', 'machine_enabled', 'daily_question_enabled', 'teams_enabled');
END $$;

-- ---------------------------------------------------------------------------
-- A new player gets things to do
-- ---------------------------------------------------------------------------
DO $$
BEGIN
  IF pg_temp.kinds('d') <> ARRAY['do_friend', 'do_tip', 'do_task'] THEN
    RAISE EXCEPTION 'new player: %', pg_temp.kinds('d');
  END IF;
  -- A lost ticket is never mentioned.
  PERFORM pg_temp.ticket('d', -8, 'lost', 3);
  IF pg_temp.kinds('d') <> ARRAY['do_friend', 'do_tip', 'do_task'] THEN
    RAISE EXCEPTION 'after a lost ticket: %', pg_temp.kinds('d');
  END IF;
END $$;

-- ---------------------------------------------------------------------------
-- Streak: a lost tip ends it, void ones do not count, two outcomes are no hit
-- ---------------------------------------------------------------------------
DO $$
BEGIN
  PERFORM pg_temp.ticket('a', -2, 'lost', 2), pg_temp.ticket('a', -3, 'won', 3.4),
          pg_temp.ticket('a', -4, 'refunded', 2), pg_temp.ticket('a', -5, 'won', 1.5),
          pg_temp.ticket('a', -5, 'won', 1.5);
  IF pg_temp.fact('a', 'hit_streak') ->> 'value' <> '2'
     OR pg_temp.fact('a', 'hits') ->> 'value' <> '3'
     OR (pg_temp.fact('a', 'best_odds') ->> 'value')::numeric <> 3.4 THEN
    RAISE EXCEPTION 'streak: %', pg_temp.read_as('a');
  END IF;
  -- Old wins are no news.
  IF pg_temp.fact('a', 'ticket_won') IS NOT NULL THEN
    RAISE EXCEPTION 'an old success is shown';
  END IF;
  PERFORM pg_temp.ticket('a', -8, 'won', 2);
  IF pg_temp.fact('a', 'ticket_won') ->> 'value' <> '20'
     OR pg_temp.fact('a', 'hit_streak') ->> 'value' <> '3' THEN
    RAISE EXCEPTION 'fresh win: %', pg_temp.read_as('a');
  END IF;
  PERFORM pg_temp.ticket('a', -8, 'lost', 2, 'away');
  IF pg_temp.fact('a', 'hit_streak') IS NOT NULL THEN
    RAISE EXCEPTION 'both outcomes of a match are a hit';
  END IF;
END $$;

-- ---------------------------------------------------------------------------
-- Challenges: waiting, running, won
-- ---------------------------------------------------------------------------
INSERT INTO public.friends (user_id, friend_id, status) VALUES (pg_temp.uid('b'), pg_temp.uid('c'), 'accepted');

DO $$
DECLARE
  v_id uuid;
BEGIN
  IF NOT 'do_challenge' = ANY (pg_temp.kinds('b')) OR 'do_friend' = ANY (pg_temp.kinds('b')) THEN
    RAISE EXCEPTION 'with a friend: %', pg_temp.kinds('b');
  END IF;

  PERFORM pg_temp.ticket('b', -20, 'open', 2);
  IF pg_temp.read_as('b') -> 0 <> '{"kind": "open_tips", "value": 1, "code": "tickets"}' THEN
    RAISE EXCEPTION 'open tips: %', pg_temp.read_as('b');
  END IF;

  INSERT INTO public.challenges (created_by, request_id, postponed_wait_hours)
  VALUES (pg_temp.uid('c'), gen_random_uuid(), 48) RETURNING id INTO v_id;
  INSERT INTO public.challenge_participants (challenge_id, user_id, side, joined_at)
  VALUES (v_id, pg_temp.uid('c'), 1, now()), (v_id, pg_temp.uid('b'), 2, NULL);
  INSERT INTO public.challenge_fixtures (challenge_id, fixture_id, home, draw, away, original_kickoff_at)
  VALUES (v_id, -20, 2.5, 3, 4, now() + interval '1 day');
  IF pg_temp.read_as('b') -> 0 <> '{"kind": "challenges_waiting", "value": 1}'
     OR 'challenges_waiting' = ANY (pg_temp.kinds('c')) THEN
    RAISE EXCEPTION 'waiting: %', pg_temp.read_as('b');
  END IF;

  UPDATE public.challenge_participants SET joined_at = now() WHERE challenge_id = v_id;
  INSERT INTO public.challenge_tips (challenge_id, user_id, fixture_id, outcome)
  VALUES (v_id, pg_temp.uid('b'), -20, 'draw'), (v_id, pg_temp.uid('c'), -20, 'home');
  UPDATE public.challenges SET status = 'accepted' WHERE id = v_id;
  IF pg_temp.read_as('b') -> 0 <> '{"kind": "challenges_running", "value": 1}'
     OR 'do_challenge' = ANY (pg_temp.kinds('b')) THEN
    RAISE EXCEPTION 'running: %', pg_temp.read_as('b');
  END IF;

  UPDATE public.challenge_fixtures SET result = 'draw' WHERE challenge_id = v_id;
  UPDATE public.challenges SET status = 'finished', winner_side = 2, closed_at = now() WHERE id = v_id;
  IF pg_temp.fact('b', 'challenge_won') ->> 'id' <> v_id::text
     OR pg_temp.fact('b', 'challenge_wins') ->> 'value' <> '1'
     OR (pg_temp.fact('b', 'best_odds') ->> 'value')::numeric <> 3
     OR 'challenge_won' = ANY (pg_temp.kinds('c')) THEN
    RAISE EXCEPTION 'won: %', pg_temp.read_as('b');
  END IF;
END $$;

-- ---------------------------------------------------------------------------
-- The machine, and close to a level or a badge
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_id uuid;
  v_step integer := public.app_setting('xp_level_step');
BEGIN
  UPDATE public.app_settings SET value = 1 WHERE key IN ('machine_enabled', 'badges_enabled');
  DELETE FROM public.machine_rounds;
  INSERT INTO public.machine_rounds (week, postponed_wait_hours) VALUES ('2026-01-05', 48) RETURNING id INTO v_id;
  INSERT INTO public.machine_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at)
  VALUES (v_id, -20, 2, 3, 4, now() + interval '1 day');
  IF (pg_temp.kinds('d'))[1] <> 'do_machine' THEN
    RAISE EXCEPTION 'open round: %', pg_temp.kinds('d');
  END IF;
  INSERT INTO public.machine_entries (round_id, user_id) VALUES (v_id, pg_temp.uid('d'));
  INSERT INTO public.machine_tips (round_id, user_id, fixture_id, outcome) VALUES (v_id, pg_temp.uid('d'), -20, 'home');
  IF pg_temp.read_as('d') -> 0 <> '{"kind": "open_tips", "value": 1, "code": "machine"}'
     OR 'do_machine' = ANY (pg_temp.kinds('d')) THEN
    RAISE EXCEPTION 'tipped round: %', pg_temp.read_as('d');
  END IF;
  UPDATE public.machine_round_fixtures SET result = 'home' WHERE round_id = v_id;
  UPDATE public.machine_entries SET result = 'won' WHERE round_id = v_id;
  UPDATE public.machine_rounds SET finished_at = now() WHERE id = v_id;
  IF pg_temp.fact('d', 'machine_won') IS NULL OR pg_temp.fact('d', 'machine_wins') ->> 'value' <> '1' THEN
    RAISE EXCEPTION 'beaten machine: %', pg_temp.read_as('d');
  END IF;

  INSERT INTO public.xp_ledger (user_id, source, reference_id, amount)
  VALUES (pg_temp.uid('d'), 'task', 'card-test', (v_step * 0.8)::integer);
  IF pg_temp.fact('d', 'level_near') ->> 'value' <> (v_step - (v_step * 0.8)::integer)::text
     OR pg_temp.fact('d', 'level_near') ->> 'other' <> '2' THEN
    RAISE EXCEPTION 'near level: %', pg_temp.read_as('d');
  END IF;

  -- Nine tasks of ten are closer than 80% of a level.
  INSERT INTO public.xp_ledger (user_id, source, reference_id, amount)
  SELECT pg_temp.uid('b'), 'task', 'card-test-' || n, 1 FROM generate_series(1, 9) n;
  IF pg_temp.fact('b', 'badge_near') <> '{"kind": "badge_near", "value": 1, "code": "tasks_10"}' THEN
    RAISE EXCEPTION 'near badge: %', pg_temp.read_as('b');
  END IF;
  INSERT INTO public.user_badges (user_id, badge_code) VALUES (pg_temp.uid('d'), 'first_hit');
  IF pg_temp.fact('d', 'badges') ->> 'value' <> '1' THEN
    RAISE EXCEPTION 'badges: %', pg_temp.read_as('d');
  END IF;
END $$;

-- ---------------------------------------------------------------------------
-- The score of the team, only while it is not behind
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  v_team uuid;
  v_round uuid;
  v_match uuid;
BEGIN
  UPDATE public.app_settings SET value = 1 WHERE key = 'teams_enabled';
  INSERT INTO public.teams (name) VALUES ('Card team') RETURNING id INTO v_team;
  INSERT INTO public.team_members (team_id, user_id, is_captain) VALUES (v_team, pg_temp.uid('a'), true);
  INSERT INTO public.team_rounds (week, postponed_wait_hours) VALUES ('2026-01-05', 48) RETURNING id INTO v_round;
  INSERT INTO public.team_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at)
  VALUES (v_round, -7, 6, 3, 1.2, now() - interval '3 days'), (v_round, -20, 2, 3, 4, now() + interval '1 day');
  INSERT INTO public.team_matches (round_id) VALUES (v_round) RETURNING id INTO v_match;
  INSERT INTO public.team_match_sides (match_id, side, round_id, team_id) VALUES (v_match, 1, v_round, v_team);
  INSERT INTO public.team_entries (round_id, user_id, team_id) VALUES (v_round, pg_temp.uid('a'), v_team);
  INSERT INTO public.team_tips (round_id, user_id, fixture_id, outcome)
  VALUES (v_round, pg_temp.uid('a'), -7, 'home'), (v_round, pg_temp.uid('a'), -20, 'home');
  IF pg_temp.read_as('a') -> 0 <> '{"kind": "open_tips", "value": 2, "code": "team"}' THEN
    RAISE EXCEPTION 'team round: %', pg_temp.read_as('a');
  END IF;
  UPDATE public.team_round_fixtures SET result = 'home' WHERE round_id = v_round AND fixture_id = -7;
  IF pg_temp.read_as('a') -> 0 ->> 'kind' <> 'team_score'
     OR (pg_temp.read_as('a') -> 0 ->> 'value')::numeric <> 2 THEN
    RAISE EXCEPTION 'leading team: %', pg_temp.read_as('a');
  END IF;
  UPDATE public.team_round_fixtures SET result = 'away' WHERE round_id = v_round AND fixture_id = -7;
  IF 'team_score' = ANY (pg_temp.kinds('a')) THEN
    RAISE EXCEPTION 'a team behind is shown';
  END IF;
END $$;

ROLLBACK;

\echo 'home highlights checks: PASS'
