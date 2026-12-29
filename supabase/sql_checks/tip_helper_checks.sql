\echo 'tip helper checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('dc000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'hint_player_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b']) AS key;

CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
-- The answer for a player.
CREATE FUNCTION pg_temp.hints(p_key text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', 'dc000000-0000-0000-0000-00000000000' || p_key, true);
  SET LOCAL ROLE authenticated;
  SELECT public.get_tip_hints() INTO v_answer;
  RESET ROLE;
  PERFORM set_config('request.jwt.claim.sub', '', true);
  RETURN v_answer;
END $$;
CREATE FUNCTION pg_temp.hint(p_key text, p_fixture bigint) RETURNS jsonb LANGUAGE sql AS $$
  SELECT h FROM jsonb_array_elements(pg_temp.hints(p_key)) h WHERE (h ->> 'fixture_id')::bigint = p_fixture;
$$;
-- The own past, like "home 5/3".
CREATE FUNCTION pg_temp.own(p_key text, p_fixture bigint) RETURNS text LANGUAGE sql AS $$
  SELECT concat_ws(' ', o ->> 'side', (o ->> 'tips') || '/' || (o ->> 'hits'))
    FROM (SELECT pg_temp.hint(p_key, p_fixture) -> 'own' AS o) x WHERE jsonb_typeof(o) = 'object';
$$;

UPDATE public.leagues SET is_enabled = false;
INSERT INTO public.leagues (id, name, is_enabled) VALUES (-1, 'Hint league', true), (-2, 'Hint cup', true);
INSERT INTO public.fixtures
  (id, league_id, season, kickoff_at, status, home_team, away_team, home_club_id, away_club_id)
VALUES
  (-1, -1, 2026, now() + interval '1 day', 'NS', 'A', 'B', -10, -11),
  (-2, -2, 2026, now() + interval '1 day', 'NS', 'C', 'A', -12, -10),
  (-3, -2, 2026, now() + interval '1 day', 'NS', 'Unknown', 'D', NULL, NULL),
  (-4, -1, 2026, now() - interval '1 minute', 'NS', 'B', 'A', -11, -10),
  (-5, -1, 2026, now() + interval '1 day', 'NS', 'C', 'B', -12, -11);
-- Played matches of A at home.
INSERT INTO public.fixtures
  (id, league_id, season, kickoff_at, status, home_team, away_team, home_club_id, away_club_id)
SELECT -100 - n, -1, 2026, now() - make_interval(days => n), 'FT', 'A', 'X', -10, -20 - n
  FROM generate_series(1, 7) n;
INSERT INTO public.league_tables (league_id, season, standings, synced_at) VALUES
  (-1, 2026, '[{"club_id": -11, "rank": 1, "group": null, "form": "WWWWL"},
               {"club_id": -10, "rank": 9, "group": null, "form": null}]', now());
INSERT INTO public.fixture_absences (fixture_id, players, synced_at) VALUES
  (-1, '[{"club_id": -10, "player": "X", "is_doubtful": false, "is_suspended": false},
         {"club_id": -10, "player": "Y", "is_doubtful": true, "is_suspended": false},
         {"club_id": -11, "player": "Z", "is_doubtful": false, "is_suspended": true}]', now());

-- Four tips of a on A in the weekly round of the machine, two of them good.
INSERT INTO public.machine_rounds (id, week, postponed_wait_hours)
VALUES ('dc100000-0000-0000-0000-000000000001', '2000-01-03', 48);
INSERT INTO public.machine_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at, result)
SELECT 'dc100000-0000-0000-0000-000000000001', -100 - n, 2, 3, 4, now(),
       (ARRAY['home', 'home', 'draw', 'away', 'void'])[n]
  FROM generate_series(1, 5) n;
INSERT INTO public.machine_entries (round_id, user_id)
VALUES ('dc100000-0000-0000-0000-000000000001', 'dc000000-0000-0000-0000-00000000000a');
INSERT INTO public.machine_tips (round_id, user_id, fixture_id, outcome, submitted_at)
SELECT 'dc100000-0000-0000-0000-000000000001', 'dc000000-0000-0000-0000-00000000000a', -100 - n, 'home',
       now() - interval '9 days'
  FROM generate_series(1, 5) n;

DO $$ BEGIN
  PERFORM pg_temp.expect('off', pg_temp.hints('a')::text, NULL);
END $$;

UPDATE public.app_settings SET value = 1 WHERE key IN ('tip_helper_enabled', 'match_data_enabled');

DO $$ BEGIN
  PERFORM pg_temp.expect('home', pg_temp.hint('a', -1) ->> 'home',
    '{"form": null, "rank": 9, "group": null, "absent": 1}');
  PERFORM pg_temp.expect('away', pg_temp.hint('b', -1) ->> 'away',
    '{"form": "WWWWL", "rank": 1, "group": null, "absent": 1}');
  PERFORM pg_temp.expect('nothing known', pg_temp.hint('a', -3)::text, NULL);
  PERFORM pg_temp.expect('started', pg_temp.hint('a', -4)::text, NULL);
  -- The void one does not count, so there are only four.
  PERFORM pg_temp.expect('too few tips', pg_temp.own('a', -1), NULL);
END $$;

-- The fifth one from a ticket, and another tip on a match that already counts.
INSERT INTO public.tickets (id, user_id, request_id, stake, total_odds, potential_payout, payout_max,
                            postponed_wait_hours, status, payout, settled_at)
VALUES ('dc200000-0000-0000-0000-000000000001', 'dc000000-0000-0000-0000-00000000000a',
        gen_random_uuid(), 10, 4, 40, 1000, 48, 'lost', 0, now());
INSERT INTO public.ticket_tips (ticket_id, fixture_id, outcome, odds, original_kickoff_at, status) VALUES
  ('dc200000-0000-0000-0000-000000000001', -106, 'home', 2, now(), 'won'),
  ('dc200000-0000-0000-0000-000000000001', -101, 'draw', 2, now(), 'lost');

DO $$ BEGIN
  -- The first match has two different tips now, so there are four again.
  PERFORM pg_temp.expect('different tips', pg_temp.own('a', -1), NULL);
  UPDATE public.app_settings SET value = 4 WHERE key = 'tip_helper_min_tips';
  PERFORM pg_temp.expect('team first', pg_temp.own('a', -1), 'home 4/2');
  PERFORM pg_temp.expect('team in another league', pg_temp.own('a', -2), 'away 4/2');
  PERFORM pg_temp.expect('league', pg_temp.own('a', -5), '4/2');
  PERFORM pg_temp.expect('other player', pg_temp.own('b', -1), NULL);

  -- Cup tips count too.
  INSERT INTO public.cups (id, series_id, name, trophy, rhythm, length, postponed_wait_hours)
  VALUES ('dc300000-0000-0000-0000-000000000001', 'dc300000-0000-0000-0000-000000000001', 'Hint cup', 1, 'week', 2, 48);
  INSERT INTO public.cup_rounds (id, cup_id, number, starts_on)
  VALUES ('dc400000-0000-0000-0000-000000000001', 'dc300000-0000-0000-0000-000000000001', 1, '2000-01-03');
  INSERT INTO public.cup_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at, result)
  VALUES ('dc400000-0000-0000-0000-000000000001', -107, 2, 3, 4, now(), 'home');
  INSERT INTO public.cup_entries (round_id, user_id)
  VALUES ('dc400000-0000-0000-0000-000000000001', 'dc000000-0000-0000-0000-00000000000a');
  INSERT INTO public.cup_tips (round_id, user_id, fixture_id, outcome)
  VALUES ('dc400000-0000-0000-0000-000000000001', 'dc000000-0000-0000-0000-00000000000a', -107, 'home');
  PERFORM pg_temp.expect('cup', pg_temp.own('a', -1), 'home 5/3');

  -- Without the data of the matches only the own past is left.
  UPDATE public.app_settings SET value = 0 WHERE key = 'match_data_enabled';
  PERFORM pg_temp.expect('no match data', pg_temp.hint('a', -1) ->> 'home', '{"absent": 0}');
  PERFORM pg_temp.expect('nothing at all', pg_temp.hints('b')::text, '[]');

  -- Tester mode.
  UPDATE public.app_settings SET value = 2 WHERE key = 'tip_helper_enabled';
  PERFORM pg_temp.expect('tester mode', pg_temp.hints('a')::text, NULL);

  IF has_function_privilege('anon', 'public.get_tip_hints()', 'EXECUTE')
     OR has_table_privilege('authenticated', 'public.all_tips', 'SELECT')
     OR has_function_privilege('anon', 'public.sees_own_tip_past(uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'privileges: a client can do too much';
  END IF;
END $$;

ROLLBACK;
\echo 'tip helper checks passed'
