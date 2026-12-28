-- The daily bonus changes day together with the rest of the game, at midnight by
-- the Hungarian calendar. Until now it was midnight UTC, one or two hours later.
-- See docs/core_logic/daily_bonus.md.

-- The calendar day of the game at a moment. The time zone is the one of
-- period_bounds().
create function public.game_day(p_at timestamptz)
returns date
language sql
stable
set search_path = ''
as $$
  -- Noon is on the same date in UTC, unless the zone is ahead by more than 12 hours.
  select ((b.starts_at + (b.ends_at - b.starts_at) / 2) at time zone 'UTC')::date
    from public.period_bounds('day', p_at) b;
$$;

revoke all on function public.game_day(timestamptz)
  from public, anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.grant_daily_bonus_if_eligible()
  RETURNS jsonb
  SECURITY DEFINER
  LANGUAGE plpgsql
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_nickname text;
  v_avatar_key text;
  v_amount integer;
  v_enabled boolean;
  v_grant_id uuid;
  -- The same day as for the tasks and the daily question.
  v_next_eligible_at timestamptz := (SELECT ends_at FROM public.period_bounds('day', now()));
  v_grant_day date := public.game_day(now());
  v_allowed boolean;
BEGIN
  PERFORM set_config('search_path', 'pg_catalog, public, auth', true);

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object(
      'granted', false,
      'amount', 0,
      'reason', 'not_authenticated',
      'next_eligible_at', v_next_eligible_at
    );
  END IF;

  -- Parallel calls wait for each other, so the second one sees the grant of the
  -- first and answers already_claimed_today instead of rate_limited.
  PERFORM pg_advisory_xact_lock(hashtext('bonus_rpc_daily'), hashtext(v_user_id::text));

  IF EXISTS (
    SELECT 1
      FROM public.reward_grants
     WHERE user_id = v_user_id AND code = 'daily_bonus' AND grant_day = v_grant_day
  ) THEN
    RETURN jsonb_build_object(
      'granted', false,
      'amount', 0,
      'reason', 'already_claimed_today',
      'next_eligible_at', v_next_eligible_at
    );
  END IF;

  v_allowed := public.consume_bonus_rpc_token(v_user_id, 'daily_bonus_rpc', 10, 5);
  IF NOT v_allowed THEN
    RETURN jsonb_build_object(
      'granted', false,
      'amount', 0,
      'reason', 'rate_limited',
      'next_eligible_at', v_next_eligible_at
    );
  END IF;

  IF NOT public.is_email_verified(v_user_id) THEN
    RETURN jsonb_build_object(
      'granted', false,
      'amount', 0,
      'reason', 'not_verified',
      'next_eligible_at', v_next_eligible_at
    );
  END IF;

  SELECT nickname, avatar_key
    INTO v_nickname, v_avatar_key
    FROM public.profiles
   WHERE id = v_user_id;

  IF v_nickname IS NULL OR btrim(v_nickname) = ''
     OR v_avatar_key IS NULL OR btrim(v_avatar_key) = '' THEN
    RETURN jsonb_build_object(
      'granted', false,
      'amount', 0,
      'reason', 'profile_incomplete',
      'next_eligible_at', v_next_eligible_at
    );
  END IF;

  SELECT amount, enabled INTO v_amount, v_enabled
    FROM public.reward_definitions
   WHERE code = 'daily_bonus';

  IF v_amount IS NULL THEN
    RETURN jsonb_build_object(
      'granted', false,
      'amount', 0,
      'reason', 'disabled',
      'next_eligible_at', v_next_eligible_at
    );
  END IF;

  IF NOT v_enabled OR v_amount <= 0 THEN
    RETURN jsonb_build_object(
      'granted', false,
      'amount', 0,
      'reason', 'disabled',
      'next_eligible_at', v_next_eligible_at
    );
  END IF;

  INSERT INTO public.reward_grants (user_id, code, amount, reason, grant_day)
    VALUES (v_user_id, 'daily_bonus', v_amount, 'daily_bonus_rpc', v_grant_day)
    ON CONFLICT (user_id, code, grant_day)
      WHERE code = 'daily_bonus' AND grant_day IS NOT NULL
      DO NOTHING
    RETURNING id INTO v_grant_id;

  IF v_grant_id IS NULL THEN
    RETURN jsonb_build_object(
      'granted', false,
      'amount', 0,
      'reason', 'already_claimed_today',
      'next_eligible_at', v_next_eligible_at
    );
  END IF;

  PERFORM public.post_coin_transaction(v_user_id, 'daily_bonus', v_amount, v_grant_day::text);

  INSERT INTO public.user_events (user_id, type, code, amount, payload)
    VALUES (
      v_user_id,
      'tippcoin_credit',
      'daily_bonus',
      v_amount,
      jsonb_build_object('source', 'rpc', 'grant_code', 'daily_bonus')
    );

  RETURN jsonb_build_object(
    'granted', true,
    'amount', v_amount,
    'reason', 'granted',
    'next_eligible_at', v_next_eligible_at
  );
END;
$$;
