\echo 'football quiz machine checks starting...'
BEGIN;

CREATE FUNCTION pg_temp.qm_uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('df000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT pg_temp.qm_uid(key), jsonb_build_object('nickname', 'qm_check_' || key,
  'avatar_key', 'default', 'consents', '["adult","terms","privacy"]'::jsonb)
FROM unnest(ARRAY['a', 'b']) key;

CREATE FUNCTION pg_temp.qm_check(p_label text, p_ok boolean) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_ok IS DISTINCT FROM true THEN RAISE EXCEPTION 'quiz machine check failed: %', p_label; END IF;
END $$;

CREATE FUNCTION pg_temp.qm_as(p_key text, p_call text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE result jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.qm_uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT to_jsonb(' || p_call || ')' INTO result;
  RESET ROLE;
  RETURN result;
END $$;

CREATE FUNCTION pg_temp.qm_play(p_key text, p_game uuid, p_action text DEFAULT 'read',
  p_position int DEFAULT NULL, p_choice int DEFAULT NULL, p_language text DEFAULT 'en')
RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.qm_as(p_key, format('public.play_football_quiz_challenge(%L, %L, %L, %L, %L)',
    p_game, p_language, p_action, p_position, p_choice));
$$;

UPDATE public.app_settings SET value = 1
WHERE key IN ('football_quiz_enabled', 'football_quiz_challenges_enabled', 'shop_enabled');
UPDATE public.app_settings SET value = 0 WHERE key = 'football_quiz_machine_enabled';
UPDATE public.app_settings SET value = 2 WHERE key = 'football_quiz_machine_per_day';
UPDATE public.app_settings SET value = 5 WHERE key = 'penalty_first_win_xp';
UPDATE public.app_settings SET value = 3 WHERE key = 'shop_penalties_per_week';
UPDATE public.app_settings SET value = 1 WHERE key = 'shop_penalty_points';

DO $$
<<qm>>
DECLARE
  req uuid := gen_random_uuid();
  game_id uuid;
  second_id uuid;
  detail jsonb;
  pack jsonb;
  picks integer[];
  correct_idx integer;
  idx integer;
BEGIN
  PERFORM pg_temp.qm_check('anon cannot start machine quiz',
    NOT has_function_privilege('anon', 'public.start_football_quiz_machine(uuid)', 'execute'));
  PERFORM pg_temp.qm_check('internal machine_pick closed to authenticated',
    NOT has_function_privilege('authenticated', 'football_quiz.machine_pick(jsonb,integer,smallint)', 'execute'));

  -- Disabled by default: machine_left is null and RPC rejects.
  PERFORM pg_temp.qm_check('disabled hides machine_left',
    (pg_temp.qm_as('a', 'public.get_football_quiz_challenge_options()')->>'machine_left') IS NULL);
  BEGIN
    PERFORM pg_temp.qm_as('a', format('public.start_football_quiz_machine(%L)', req));
    RAISE EXCEPTION 'machine quiz started while disabled';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Enable for everyone.
  UPDATE public.app_settings SET value = 1 WHERE key = 'football_quiz_machine_enabled';
  PERFORM pg_temp.qm_check('enabled exposes machine_left',
    (pg_temp.qm_as('a', 'public.get_football_quiz_challenge_options()')->>'machine_left')::int = 2);

  -- 1. Force a tie after 5 questions -> sudden death -> player wins on question 6.
  game_id := (pg_temp.qm_as('a', format('public.start_football_quiz_machine(%L)', req))->>'id')::uuid;
  PERFORM pg_temp.qm_check('starts machine game', game_id IS NOT NULL);
  PERFORM pg_temp.qm_check('request idempotent',
    game_id::text = pg_temp.qm_as('a', format('public.start_football_quiz_machine(%L)', req))->>'id');
  PERFORM pg_temp.qm_check('rolled strength in 1..3',
    (SELECT machine_strength BETWEEN 1 AND 3 FROM football_quiz.games WHERE id = game_id));
  PERFORM pg_temp.qm_check('outsider cannot read machine game', pg_temp.qm_play('b', game_id) IS NULL);

  SELECT questions, machine_guesses INTO pack, picks FROM football_quiz.games WHERE id = game_id;
  -- Before answering, turns is absent and question has no solution.
  detail := pg_temp.qm_play('a', game_id);
  PERFORM pg_temp.qm_check('no turns before first answer',
    NOT (detail ? 'turns') AND NOT (detail->'question' ? 'correct'));

  -- Answer each of the 5 questions with the exact same outcome as the machine (so 5th ends in tie).
  FOR idx IN 0..4 LOOP
    detail := pg_temp.qm_play('a', game_id, 'answer', idx, picks[idx + 1]);
    PERFORM pg_temp.qm_check('turns only exposes answered questions',
      jsonb_array_length(detail->'turns') = idx + 1
      AND detail->'turns'->idx ? 'machine_choice'
      AND detail->'turns'->idx ? 'correct');
  END LOOP;

  detail := pg_temp.qm_play('a', game_id);
  PERFORM pg_temp.qm_check('tie triggers sudden death',
    detail->>'status' = 'open'
    AND (detail->>'sudden_death')::boolean = true
    AND (detail->>'total_questions')::int = 6
    AND detail ? 'question'
    AND (detail->>'tied_score') IS NOT NULL);

  -- Force the 6th question so player answers correctly and machine misses -> player wins!
  SELECT questions INTO pack FROM football_quiz.games WHERE id = game_id;
  correct_idx := football_quiz.correct_slot(pack->5);
  UPDATE football_quiz.games
     SET machine_guesses[6] = (correct_idx + 1) % 4
   WHERE id = game_id;

  detail := pg_temp.qm_play('a', game_id, 'answer', 5, correct_idx, 'hu');
  PERFORM pg_temp.qm_check('sudden death win finishes immediately',
    detail->>'status' = 'finished'
    AND (detail->>'is_machine')::boolean = true
    AND (detail->>'total_questions')::int = 6
    AND jsonb_array_length(detail->'review') = 6
    AND detail->'review'->5 ? 'machine_choice'
    AND detail->'players'->0->>'id' = pg_temp.qm_uid('a')::text
    AND (detail->'players'->0->>'xp')::int = 5);

  PERFORM pg_temp.qm_check('no user_events spam for machine game',
    NOT EXISTS (SELECT 1 FROM public.user_events WHERE type = 'football_quiz' AND payload->>'game_id' = game_id::text));

  PERFORM public.award_shop_points(pg_temp.qm_uid('a'));
  PERFORM pg_temp.qm_check('machine quiz earns shared TippDuck',
    EXISTS (SELECT 1 FROM public.shop_ledger
             WHERE user_id = pg_temp.qm_uid('a') AND type = 'football_quiz'
               AND reference_id = game_id::text AND amount = 1));

  -- 2. Second game uses up the daily limit (2/day); third is rejected with too_many_games.
  second_id := (pg_temp.qm_as('a', format('public.start_football_quiz_machine(%L)', gen_random_uuid()))->>'id')::uuid;
  PERFORM pg_temp.qm_check('second game starts', second_id IS NOT NULL);
  PERFORM pg_temp.qm_check('daily limit reached',
    (pg_temp.qm_as('a', 'public.get_football_quiz_challenge_options()')->>'machine_left')::int = 0);
  PERFORM pg_temp.qm_check('third game rejected',
    pg_temp.qm_as('a', format('public.start_football_quiz_machine(%L)', gen_random_uuid()))->>'reason' = 'too_many_games');

  -- 3. Abandoned machine game expires cleanly.
  UPDATE football_quiz.games SET expires_at = now() - interval '1 minute' WHERE id = second_id;
  PERFORM football_quiz.close_challenges();
  PERFORM pg_temp.qm_check('abandoned machine game expires',
    pg_temp.qm_play('a', second_id)->>'status' = 'expired');
END $$;

ROLLBACK;
\echo 'football quiz machine checks passed'
