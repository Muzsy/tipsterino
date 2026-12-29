\echo 'membership checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

INSERT INTO auth.users (id, raw_user_meta_data)
SELECT ('dc000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'club_player_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  FROM unnest(ARRAY['a', 'b', 'c']) AS key;

CREATE FUNCTION pg_temp.uid(p_key text) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('dc000000-0000-0000-0000-00000000000' || p_key)::uuid;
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
-- What a player may do now: games against the machine, challenges, shirt, own past, cup.
CREATE FUNCTION pg_temp.rights(p_key text) RETURNS text LANGUAGE sql AS $$
  SELECT concat_ws(' ', s ->> 'machine_games_per_day', s ->> 'challenges_per_day',
                   public.can_design_shirt(pg_temp.uid(p_key)), public.sees_own_tip_past(pg_temp.uid(p_key)),
                   public.gets_monthly_gift(pg_temp.uid(p_key)), coalesce(public.cup_refusal(pg_temp.uid(p_key)), 'cup'))
    FROM pg_temp.act(p_key, 'public.get_app_settings()') AS s;
$$;
-- News from Stripe about a subscription whose period started p_start ago.
CREATE FUNCTION pg_temp.news(p_id text, p_key text, p_status text, p_interval text, p_start interval,
                             p_ends_at timestamptz DEFAULT NULL) RETURNS void LANGUAGE sql AS $$
  SELECT public.apply_membership(p_id, pg_temp.uid(p_key), 'cus_' || p_key, p_status, p_interval,
    now() - p_start, now() - p_start, now() - p_start + ('1 ' || p_interval)::interval, p_ends_at, false);
$$;
CREATE FUNCTION pg_temp.months(p_id text) RETURNS text LANGUAGE sql AS $$
  SELECT count(*)::text FROM public.club_months WHERE subscription_id = p_id;
$$;
CREATE FUNCTION pg_temp.queue() RETURNS text LANGUAGE sql AS $$
  SELECT coalesce(string_agg(subscription_id || ' ' || is_refunded, ', ' ORDER BY subscription_id), '')
    FROM public.get_subscription_cancellations();
$$;

DO $$
BEGIN
  IF has_function_privilege('authenticated', 'public.is_member(uuid)', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.start_membership_payment(uuid, boolean)', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.get_billing_customer(uuid)', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.apply_membership(text, uuid, text, text, text, timestamptz, timestamptz, timestamptz, timestamptz, boolean)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.get_membership()', 'EXECUTE')
     OR has_table_privilege('authenticated', 'public.memberships', 'SELECT')
     OR has_table_privilege('authenticated', 'public.billing_customers', 'SELECT') THEN
    RAISE EXCEPTION 'too many privileges';
  END IF;

  PERFORM pg_temp.expect('starts switched off', public.app_setting('membership_enabled')::text, '0');
  UPDATE public.app_settings SET value = 1
   WHERE key IN ('own_shirt_enabled', 'tip_helper_enabled', 'monthly_gifts_enabled', 'cups_enabled');

  -- While it cannot be bought, everybody has everything but the higher limits.
  PERFORM pg_temp.expect('free in the beta', pg_temp.rights('a'), '1 2 t t t cup');
  PERFORM pg_temp.expect('nothing to see', pg_temp.act('a', 'public.get_membership()')::text, NULL);
  PERFORM pg_temp.expect('nothing to buy',
    public.start_membership_payment(pg_temp.uid('a'), false) ->> 'reason', 'not_available');

  -- For the testers only.
  UPDATE public.app_settings SET value = 2 WHERE key = 'membership_enabled';
  INSERT INTO public.testers (user_id) VALUES (pg_temp.uid('a'));
  PERFORM pg_temp.expect('a tester without it', pg_temp.rights('a'), '1 2 f f f members_only');
  PERFORM pg_temp.expect('others as before', pg_temp.rights('b'), '1 2 t t t cup');
  PERFORM pg_temp.expect('others cannot buy',
    public.start_membership_payment(pg_temp.uid('b'), false) ->> 'reason', 'not_available');

  UPDATE public.app_settings SET value = 1 WHERE key = 'membership_enabled';
  PERFORM pg_temp.expect('without it', pg_temp.rights('b'), '1 2 f f f members_only');
  PERFORM pg_temp.expect('can buy', public.start_membership_payment(pg_temp.uid('a'), false) ->> 'status', 'ok');
  PERFORM pg_temp.expect('not from abroad',
    public.start_membership_payment(pg_temp.uid('a'), true) ->> 'reason', 'not_available');
  PERFORM public.save_payment_session(pg_temp.uid('a'), 'cs_1');
  PERFORM pg_temp.expect('the open page',
    public.start_membership_payment(pg_temp.uid('a'), false) ->> 'open_session_id', 'cs_1');

  -- An unfinished payment gives nothing.
  PERFORM pg_temp.news('sub_a', 'a', 'incomplete', 'month', '0');
  PERFORM pg_temp.expect('unfinished', pg_temp.rights('a'), '1 2 f f f members_only');
  PERFORM pg_temp.expect('no month yet', pg_temp.months('sub_a'), '0');
  PERFORM pg_temp.news('sub_a', 'a', 'active', 'month', '0');
  PERFORM pg_temp.news('sub_a', 'a', 'active', 'month', '0');
  PERFORM pg_temp.expect('paid', pg_temp.rights('a'), '5 10 t t t cup');
  PERFORM pg_temp.expect('one month', pg_temp.months('sub_a'), '1');
  PERFORM pg_temp.expect('only for the one who paid', pg_temp.rights('b'), '1 2 f f f members_only');
  PERFORM pg_temp.expect('not twice',
    public.start_membership_payment(pg_temp.uid('a'), false) ->> 'reason', 'already_member');
  PERFORM pg_temp.expect('seen by the member',
    (SELECT concat_ws(' ', m ->> 'status', m ->> 'interval', m ->> 'renews_at' IS NOT NULL, m ->> 'ends_at' IS NULL,
                      m ->> 'withdraw_until' IS NOT NULL)
       FROM (SELECT pg_temp.act('a', 'public.get_membership()') -> 'membership' AS m) x), 'active month t t t');
  PERFORM pg_temp.expect('can be withdrawn',
    public.get_billing_customer(pg_temp.uid('a')) ->> 'withdrawable_id', 'sub_a');
  PERFORM pg_temp.expect('customer', public.get_billing_customer(pg_temp.uid('a')) ->> 'customer_id', 'cus_a');

  -- 14 days after the day of the purchase, in Hungary.
  PERFORM pg_temp.expect('last day',
    public.withdrawal_until('2027-01-01 23:30+01')::text, ('2027-01-16 00:00+01'::timestamptz)::text);
  UPDATE public.memberships SET started_at = now() - interval '16 days' WHERE subscription_id = 'sub_a';
  PERFORM pg_temp.expect('too late', public.get_billing_customer(pg_temp.uid('a')) ->> 'withdrawable_id', NULL);

  -- A renewal that fails keeps the rights for a while, but is no paid month.
  PERFORM pg_temp.news('sub_a', 'a', 'past_due', 'month', '1 day');
  PERFORM pg_temp.expect('card tried again', pg_temp.rights('a'), '5 10 t t t cup');
  PERFORM pg_temp.expect('not paid', pg_temp.months('sub_a'), '0');
  PERFORM pg_temp.news('sub_a', 'a', 'active', 'month', '1 day');
  -- Late news about the renewal, then no news at all.
  UPDATE public.memberships SET period_end = now() - interval '2 days' WHERE subscription_id = 'sub_a';
  PERFORM pg_temp.expect('late renewal', public.is_member(pg_temp.uid('a'))::text, 'true');
  UPDATE public.memberships SET period_end = now() - interval '4 days' WHERE subscription_id = 'sub_a';
  PERFORM pg_temp.expect('no renewal', public.is_member(pg_temp.uid('a'))::text, 'false');

  -- Cancelled: until the end of what is paid, not longer. What ended stays ended.
  PERFORM pg_temp.news('sub_a', 'a', 'active', 'month', '1 day', now() + interval '1 hour');
  PERFORM pg_temp.expect('until the end', public.is_member(pg_temp.uid('a'))::text, 'true');
  PERFORM pg_temp.expect('shows the end',
    (pg_temp.act('a', 'public.get_membership()') #>> '{membership,renews_at}'), NULL);
  PERFORM pg_temp.news('sub_a', 'a', 'active', 'month', '1 day', now() - interval '1 minute');
  PERFORM pg_temp.expect('over', pg_temp.rights('a'), '1 2 f f f members_only');
  PERFORM pg_temp.news('sub_a', 'a', 'canceled', 'month', '1 day', now());
  PERFORM pg_temp.news('sub_a', 'a', 'active', 'month', '1 day');
  PERFORM pg_temp.expect('not revived', public.is_member(pg_temp.uid('a'))::text, 'false');

  -- A year is written ahead, and what is left goes when it is cancelled at once.
  PERFORM pg_temp.news('sub_b', 'b', 'active', 'year', '0');
  PERFORM pg_temp.expect('twelve months', pg_temp.months('sub_b'), '12');
  -- Bought twice: the later one goes back, and changes nothing else.
  PERFORM pg_temp.news('sub_b2', 'b', 'active', 'month', '-1 minute');
  PERFORM pg_temp.expect('given back', pg_temp.queue(), 'sub_b2 true');
  PERFORM pg_temp.expect('no month of it', pg_temp.months('sub_b2'), '0');
  PERFORM public.finish_subscription_cancellation('sub_b2');
  PERFORM pg_temp.news('sub_b2', 'b', 'canceled', 'month', '-1 minute', now());
  PERFORM pg_temp.expect('still a member', public.is_member(pg_temp.uid('b'))::text, 'true');
  PERFORM pg_temp.news('sub_b', 'b', 'canceled', 'year', '0', now());
  PERFORM pg_temp.expect('no months ahead', pg_temp.months('sub_b'), '1');

  -- Switched off again: a member still sees it, and can stop it.
  PERFORM pg_temp.news('sub_c', 'c', 'active', 'month', '0');
  UPDATE public.app_settings SET value = 0 WHERE key = 'membership_enabled';
  PERFORM pg_temp.expect('still seen', pg_temp.act('c', 'public.get_membership()') #>> '{membership,status}', 'active');

  -- A deleted account pays no more. An ended subscription is left alone.
  DELETE FROM auth.users WHERE id IN (pg_temp.uid('b'), pg_temp.uid('c'));
  PERFORM pg_temp.expect('stopped', pg_temp.queue(), 'sub_c false');
  PERFORM public.finish_subscription_cancellation('sub_c');
  PERFORM pg_temp.news('sub_late', 'c', 'active', 'month', '0');
  PERFORM pg_temp.expect('paid after that', pg_temp.queue(), 'sub_late true');
END $$;

ROLLBACK;
\echo 'membership checks passed'
