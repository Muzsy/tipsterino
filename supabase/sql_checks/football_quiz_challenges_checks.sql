\echo 'football quiz challenge checks starting...'
BEGIN;

CREATE FUNCTION pg_temp.quiz_uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('de000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT pg_temp.quiz_uid(key), jsonb_build_object('nickname', 'quiz_check_' || key,
  'avatar_key', 'default', 'consents', '["adult","terms","privacy"]'::jsonb)
FROM unnest(ARRAY['a', 'b', 'c', 'd']) key;

CREATE FUNCTION pg_temp.quiz_check(p_label text, p_ok boolean) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_ok IS DISTINCT FROM true THEN RAISE EXCEPTION 'quiz check failed: %', p_label; END IF;
END $$;

CREATE FUNCTION pg_temp.quiz_as(p_key text, p_call text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE result jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.quiz_uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT to_jsonb(' || p_call || ')' INTO result;
  RESET ROLE;
  RETURN result;
END $$;

CREATE FUNCTION pg_temp.quiz_play(p_key text, p_game uuid, p_action text DEFAULT 'read',
  p_position int DEFAULT NULL, p_choice int DEFAULT NULL, p_language text DEFAULT 'en')
RETURNS jsonb LANGUAGE sql AS $$
  SELECT pg_temp.quiz_as(p_key, format('public.play_football_quiz_challenge(%L, %L, %L, %L, %L)',
    p_game, p_language, p_action, p_position, p_choice));
$$;

INSERT INTO public.friends (user_id, friend_id, status)
SELECT pg_temp.quiz_uid('a'), pg_temp.quiz_uid(key), 'pending' FROM unnest(ARRAY['b','c']) key;
INSERT INTO public.push_subscriptions (endpoint,user_id,p256dh,auth,locale)
VALUES ('https://quiz-check.invalid/push',pg_temp.quiz_uid('b'),'fixture','fixture','hu');
UPDATE public.friends SET status = 'accepted' WHERE user_id = pg_temp.quiz_uid('a');

UPDATE public.app_settings SET value = 1
WHERE key IN ('football_quiz_enabled','football_quiz_challenges_enabled','shop_enabled','push_enabled');
UPDATE public.app_settings SET value = CASE key WHEN 'shop_penalties_per_week' THEN 3
  WHEN 'penalty_first_win_xp' THEN 5 ELSE 1 END
WHERE key IN ('shop_penalties_per_week','penalty_first_win_xp','shop_penalty_points');

DO $$
<<quiz_check>>
DECLARE
  req uuid := gen_random_uuid();
  game_id uuid;
  another_id uuid;
  start_call text := 'public.start_football_quiz_challenge';
  detail jsonb;
  host jsonb;
  guest jsonb;
  review jsonb;
  pack jsonb;
  correct_index integer;
  idx integer;
  prior integer;
BEGIN
  PERFORM pg_temp.quiz_check('anonymous cannot start', NOT has_function_privilege(
    'anon', 'public.start_football_quiz_challenge(uuid,uuid[])', 'execute'));
  PERFORM pg_temp.quiz_check('quiz storage private', NOT has_table_privilege('authenticated','football_quiz.games','select'));
  PERFORM pg_temp.quiz_check('no solo challenge',
    pg_temp.quiz_as('a', format('%s(%L, ARRAY[]::uuid[])',start_call,req))->>'reason' = 'not_friends');
  PERFORM pg_temp.quiz_check('only accepted friends',
    pg_temp.quiz_as('a', format('%s(%L, ARRAY[%L]::uuid[])',start_call,req,pg_temp.quiz_uid('d')))->>'reason' = 'not_friends');
  BEGIN
    PERFORM pg_temp.quiz_as('a','public.start_football_quiz(''en'')');
    RAISE EXCEPTION 'legacy solo unexpectedly started';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  game_id := (pg_temp.quiz_as('a', format('%s(%L, ARRAY[%L,%L]::uuid[])',
    start_call,req,pg_temp.quiz_uid('b'),pg_temp.quiz_uid('c')))->>'id')::uuid;
  PERFORM pg_temp.quiz_check('starts', game_id IS NOT NULL);
  PERFORM pg_temp.quiz_check('request idempotent', game_id::text = pg_temp.quiz_as('a',
    format('%s(%L, ARRAY[%L,%L]::uuid[])',start_call,req,pg_temp.quiz_uid('b'),pg_temp.quiz_uid('c')))->>'id');
  PERFORM pg_temp.quiz_check('outsider cannot read', pg_temp.quiz_play('d',game_id) IS NULL);
  PERFORM pg_temp.quiz_check('invitation in inbox', EXISTS (
    SELECT 1 FROM public.user_events WHERE user_id=pg_temp.quiz_uid('b') AND type='football_quiz' AND code='invited'
      AND payload->>'game_id'=game_id::text));
  PERFORM pg_temp.quiz_check('invitation queues a push', EXISTS (
    SELECT 1 FROM public.push_queue WHERE user_id=pg_temp.quiz_uid('b') AND kind='football_quiz'));

  PERFORM pg_temp.quiz_check('invited sees no question until accept', NOT (pg_temp.quiz_play('b',game_id) ? 'question'));
  PERFORM pg_temp.quiz_play('b',game_id,'accept');
  PERFORM pg_temp.quiz_play('c',game_id,'accept');
  SELECT questions INTO pack FROM football_quiz.games WHERE id=game_id;
  PERFORM pg_temp.quiz_check('five shared questions', jsonb_array_length(pack)=5);

  -- Use up one participant's first-win XP and all three shared TippDuck slots.
  INSERT INTO public.xp_ledger (user_id,source,reference_id,amount)
  VALUES (pg_temp.quiz_uid('b'),'penalty','first_win:' || public.game_day(now()),5);
  PERFORM public.post_shop_points(pg_temp.quiz_uid('b'),'penalty',1,gen_random_uuid()::text,now());
  PERFORM public.post_shop_points(pg_temp.quiz_uid('b'),'more_less',1,gen_random_uuid()::text,now());
  PERFORM public.post_shop_points(pg_temp.quiz_uid('b'),'card_battle',1,gen_random_uuid()::text,now());

  FOR idx IN 0..4 LOOP
    host := pg_temp.quiz_play('a',game_id);
    guest := pg_temp.quiz_play('b',game_id,p_language=>'hu');
    PERFORM pg_temp.quiz_check('same question order with each translation',
      host->'question'->'prompt'=pack->idx->'translations'->'en'->'prompt'
      AND guest->'question'->'prompt'=pack->idx->'translations'->'hu'->'prompt');
    PERFORM pg_temp.quiz_check('options share shuffle and solutions stay hidden',
      host->'question'->'options'->0 = pack->idx->'translations'->'en'->'options'->((pack->idx->'order'->>0)::int)
      AND guest->'question'->'options'->0 = pack->idx->'translations'->'hu'->'options'->((pack->idx->'order'->>0)::int)
      AND NOT (host->'question' ? 'correct') AND NOT (guest ? 'review'));
    SELECT (ordinality - 1)::integer INTO correct_index
      FROM jsonb_array_elements_text(pack->idx->'order') WITH ORDINALITY AS o(value, ordinality)
      WHERE value=pack->idx->>'correct';
    PERFORM pg_temp.quiz_play('a',game_id,'answer',idx,correct_index);
    PERFORM pg_temp.quiz_play('b',game_id,'answer',idx,(correct_index+1)%4,'hu');
    PERFORM pg_temp.quiz_play('c',game_id,'answer',idx,(correct_index+1)%4);
    PERFORM pg_temp.quiz_play('b',game_id,'answer',idx,correct_index); -- Retry cannot change the choice.
  END LOOP;
  detail := pg_temp.quiz_play('a',game_id);
  review := detail->'review';
  PERFORM pg_temp.quiz_check('winner and review', detail->>'status'='finished'
    AND detail->'players'->0->>'score'='5' AND detail->'players'->0->>'xp'='5'
    AND jsonb_array_length(review)=5 AND review->0 ? 'explanation');
  PERFORM pg_temp.quiz_check('one shared win grant', (SELECT count(*)=1 FROM public.xp_ledger
    WHERE user_id=pg_temp.quiz_uid('a') AND source='penalty' AND reference_id='first_win:'||public.game_day(now())));
  PERFORM pg_temp.quiz_check('unchanged retried answer', (SELECT score=0 FROM football_quiz.players
    WHERE user_id=pg_temp.quiz_uid('b') AND players.game_id=quiz_check.game_id));
  PERFORM public.award_shop_points(pg_temp.quiz_uid('a'));
  PERFORM public.award_shop_points(pg_temp.quiz_uid('b'));
  PERFORM public.award_shop_points(pg_temp.quiz_uid('c'));
  PERFORM pg_temp.quiz_check('ducks for a win and a loss within shared quota',
    (SELECT count(*)=2 FROM public.shop_ledger WHERE type='football_quiz' AND reference_id=game_id::text AND amount=1));
  PERFORM pg_temp.quiz_check('quiz counts in the weekly shop view',
    pg_temp.quiz_as('a','public.get_shop()')->'week'->>'penalties'='1');

  another_id := (pg_temp.quiz_as('a',format('%s(%L,ARRAY[%L]::uuid[])',start_call,gen_random_uuid(),pg_temp.quiz_uid('b')))->>'id')::uuid;
  PERFORM pg_temp.quiz_play('b',another_id,'accept');
  FOR idx IN 0..4 LOOP
    PERFORM pg_temp.quiz_play('a',another_id,'answer',idx,0);
    PERFORM pg_temp.quiz_play('b',another_id,'answer',idx,0);
  END LOOP;
  detail := pg_temp.quiz_play('b',another_id);
  PERFORM pg_temp.quiz_check('tie closes with no extra XP',
    detail->>'status'='finished' AND detail->'players'->0->>'score'=detail->'players'->1->>'score');
  SELECT count(*) INTO prior FROM public.xp_ledger
    WHERE user_id IN (pg_temp.quiz_uid('a'),pg_temp.quiz_uid('b')) AND source='penalty';
  PERFORM pg_temp.quiz_check('no additional grant on tie',prior=2);

  another_id := (pg_temp.quiz_as('a',format('%s(%L,ARRAY[%L]::uuid[])',start_call,gen_random_uuid(),pg_temp.quiz_uid('b')))->>'id')::uuid;
  UPDATE football_quiz.games SET expires_at = now() - interval '1 minute' WHERE id=another_id;
  PERFORM football_quiz.close_challenges();
  PERFORM pg_temp.quiz_check('abandoned game expires',pg_temp.quiz_play('a',another_id)->>'status'='expired');
  PERFORM pg_temp.quiz_check('no review for expired',NOT (pg_temp.quiz_play('a',another_id) ? 'review'));
END $$;

ROLLBACK;
\echo 'football quiz challenge checks passed'
