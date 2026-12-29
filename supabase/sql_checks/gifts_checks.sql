\echo 'gifts checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('db000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'gift_player_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('db000000-0000-0000-0000-00000000000' || p_key)::uuid;
$$;
CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
-- Calls a function as a player.
CREATE FUNCTION pg_temp.act(p_key text, p_call text) RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE v_answer jsonb;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(p_key)::text, true);
  SET LOCAL ROLE authenticated;
  EXECUTE 'SELECT to_jsonb(' || p_call || ')' INTO v_answer;
  RESET ROLE;
  PERFORM set_config('request.jwt.claim.sub', '', true);
  RETURN v_answer;
END $$;
-- The state of one gift of a player, like "owned new used".
CREATE FUNCTION pg_temp.gift(p_key text, p_code text) RETURNS text LANGUAGE sql AS $$
  SELECT coalesce(concat_ws(' ', CASE WHEN (g ->> 'is_owned')::boolean THEN 'owned' END,
                            CASE WHEN (g ->> 'is_new')::boolean THEN 'new' END,
                            CASE WHEN (g ->> 'is_used')::boolean THEN 'used' END), '')
    FROM jsonb_array_elements(pg_temp.act(p_key, 'public.get_my_gifts()') -> 'gifts') g
   WHERE g ->> 'code' = p_code;
$$;
-- What another player sees after a challenge won by a.
CREATE FUNCTION pg_temp.scene() RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.act('b', 'public.get_challenge(''db100000-0000-0000-0000-000000000001'')') ->> 'gift_celebration';
$$;
CREATE FUNCTION pg_temp.fails(p_key text, p_call text) RETURNS text LANGUAGE plpgsql AS $$
BEGIN
  PERFORM pg_temp.act(p_key, p_call);
  RETURN 'no error';
EXCEPTION WHEN OTHERS THEN
  RETURN SQLERRM;
END $$;
-- The app writes the avatar into the table itself.
CREATE FUNCTION pg_temp.wear(p_code text) RETURNS text LANGUAGE sql AS $$
  UPDATE public.profiles SET avatar_key = p_code WHERE id = auth.uid() RETURNING avatar_key;
$$;

-- Gifts around today, whenever the checks run.
DELETE FROM public.monthly_gifts;
INSERT INTO public.monthly_gifts (month, kind, code)
SELECT (public.gift_month() + make_interval(months => step))::date, kind, code
  FROM (VALUES (-2, 'celebration', 'gift_past'), (-1, 'avatar', 'gift_last'), (0, 'avatar', 'gift_now'),
               (1, 'celebration', 'gift_next')) AS v (step, kind, code);

INSERT INTO public.challenges (id, created_by, request_id, status, winner_side, postponed_wait_hours, closed_at)
VALUES ('db100000-0000-0000-0000-000000000001', pg_temp.uid('a'), gen_random_uuid(), 'finished', 1, 48, now());
INSERT INTO public.challenge_participants (challenge_id, user_id, side, joined_at)
VALUES ('db100000-0000-0000-0000-000000000001', pg_temp.uid('a'), 1, now()),
       ('db100000-0000-0000-0000-000000000001', pg_temp.uid('b'), 2, now());

DO $$
BEGIN
  IF has_function_privilege('anon', 'public.get_my_gifts()', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.gets_monthly_gift(uuid)', 'EXECUTE')
     OR has_table_privilege('authenticated', 'public.user_gifts', 'INSERT')
     OR has_table_privilege('authenticated', 'public.club_months', 'INSERT') THEN
    RAISE EXCEPTION 'too many privileges';
  END IF;

  PERFORM pg_temp.expect('starts switched off', public.app_setting('monthly_gifts_enabled')::text, '0');
  PERFORM pg_temp.expect('nothing while off', pg_temp.act('a', 'public.get_my_gifts()')::text, NULL);
  UPDATE public.app_settings SET value = 1 WHERE key = 'monthly_gifts_enabled';

  -- The gift of this month comes by itself, the others do not.
  PERFORM pg_temp.expect('this month', pg_temp.gift('a', 'gift_now'), 'owned new');
  PERFORM pg_temp.expect('not the next', pg_temp.gift('a', 'gift_next'), '');
  PERFORM pg_temp.expect('no others yet', (SELECT count(*)::text FROM public.user_gifts
    WHERE user_id = pg_temp.uid('a')), '1');

  -- Only an own avatar can be worn.
  PERFORM pg_temp.expect('not opened by b', pg_temp.fails('b', 'pg_temp.wear(''gift_now'')'), 'avatar_not_owned');
  PERFORM pg_temp.expect('someone else''s', pg_temp.fails('a', 'pg_temp.wear(''gift_last'')'), 'avatar_not_owned');
  PERFORM pg_temp.expect('not a gift of a', pg_temp.fails('a', 'public.use_gift(''gift_last'', true)'), 'invalid_gift');
  PERFORM pg_temp.act('a', 'public.use_gift(''gift_now'', false)');
  PERFORM pg_temp.expect('put away', pg_temp.gift('a', 'gift_now'), 'owned');
  PERFORM pg_temp.act('a', 'public.use_gift(''gift_now'', true)');
  PERFORM pg_temp.expect('worn', pg_temp.gift('a', 'gift_now'), 'owned used');
  PERFORM pg_temp.act('a', 'pg_temp.wear(''fox'')');
  PERFORM pg_temp.act('a', 'pg_temp.wear(''gift_now'')');
  PERFORM pg_temp.expect('worn again', pg_temp.gift('a', 'gift_now'), 'owned used');

  -- A member gets the gift of every paid month, the ones ahead only in time.
  PERFORM pg_temp.expect('no badge', pg_temp.act('b', format('public.get_club_badge(%L)', pg_temp.uid('a')))::text, NULL);
  INSERT INTO public.club_months (user_id, month)
  SELECT pg_temp.uid('a'), (public.gift_month() + make_interval(months => step))::date
    FROM unnest(ARRAY[-2, 0, 1]) AS step;
  PERFORM pg_temp.expect('paid months alone are no badge',
    pg_temp.act('b', format('public.get_club_badge(%L)', pg_temp.uid('a')))::text, NULL);
  INSERT INTO public.memberships (subscription_id, user_id, status, billing_interval, started_at,
                                  period_start, period_end, is_abroad)
  VALUES ('sub_gifts', pg_temp.uid('a'), 'active', 'month', now() - interval '3 months', now(),
          now() + interval '1 month', false);
  PERFORM pg_temp.expect('of a paid month', pg_temp.gift('a', 'gift_past'), 'owned new');
  PERFORM pg_temp.expect('of a missed month', coalesce(pg_temp.gift('a', 'gift_last'), ''), '');
  PERFORM pg_temp.expect('of a month ahead', pg_temp.gift('a', 'gift_next'), '');
  PERFORM pg_temp.expect('months so far', pg_temp.act('a', 'public.get_my_gifts()') ->> 'club_months', '2');
  PERFORM pg_temp.expect('badge', pg_temp.act('b', format('public.get_club_badge(%L)', pg_temp.uid('a')))::text, '2');
  PERFORM pg_temp.act('a', 'public.set_club_badge_hidden(true)');
  PERFORM pg_temp.expect('hidden badge', pg_temp.act('b', format('public.get_club_badge(%L)', pg_temp.uid('a')))::text, NULL);
  PERFORM pg_temp.act('a', 'public.set_club_badge_hidden(false)');
  INSERT INTO public.blocks (blocker_id, blocked_id) VALUES (pg_temp.uid('a'), pg_temp.uid('c'));
  PERFORM pg_temp.expect('blocked', pg_temp.act('c', format('public.get_club_badge(%L)', pg_temp.uid('a')))::text, NULL);
  UPDATE public.memberships SET status = 'canceled' WHERE subscription_id = 'sub_gifts';
  PERFORM pg_temp.expect('over', pg_temp.act('b', format('public.get_club_badge(%L)', pg_temp.uid('a')))::text, NULL);
  PERFORM pg_temp.expect('gifts stay', pg_temp.gift('a', 'gift_past'), 'owned new');

  -- The scene of the winner. It and the celebration from the shop replace each other.
  PERFORM pg_temp.expect('no scene yet', pg_temp.scene(), NULL);
  PERFORM pg_temp.act('a', 'public.use_gift(''gift_past'', true)');
  PERFORM pg_temp.expect('scene', pg_temp.scene(), 'gift_past');
  INSERT INTO public.user_items (user_id, item_code) VALUES (pg_temp.uid('a'), 'celebration_confetti');
  PERFORM pg_temp.act('a', 'public.use_shop_item(''celebration'', ''celebration_confetti'')');
  PERFORM pg_temp.expect('replaced by the shop', pg_temp.scene(), NULL);
  PERFORM pg_temp.act('a', 'public.use_gift(''gift_past'', true)');
  PERFORM pg_temp.expect('replaces the shop', (SELECT celebration FROM public.shop_looks WHERE user_id = pg_temp.uid('a')), NULL);
  PERFORM pg_temp.act('a', 'public.use_gift(''gift_past'', false)');
  PERFORM pg_temp.expect('taken off', pg_temp.scene(), NULL);

  -- Everything goes with the account.
  PERFORM pg_temp.act('a', 'public.use_gift(''gift_past'', true)');
  DELETE FROM public.profiles WHERE id = pg_temp.uid('a');
  PERFORM pg_temp.expect('deleted', (SELECT count(*)::text FROM public.user_gifts WHERE user_id = pg_temp.uid('a')), '0');
END $$;

ROLLBACK;
\echo 'gifts checks passed'
