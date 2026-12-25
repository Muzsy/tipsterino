-- Migration 20261225131000: TippCoin ledger
--
-- coins_ledger holds one row per movement. post_coin_transaction() is the only
-- writer: it adds the row and updates user_stats.tippcoins in one transaction.

CREATE TABLE public.coins_ledger (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  type text NOT NULL,
  amount integer NOT NULL,
  balance_after integer NOT NULL CHECK (balance_after >= 0),
  -- What the movement belongs to: grant day, ticket id, correction id.
  reference_id text NOT NULL CHECK (btrim(reference_id) <> ''),
  note text,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT coins_ledger_type_sign CHECK (
    CASE
      WHEN type IN ('opening_balance', 'signup_bonus', 'daily_bonus', 'payout', 'refund')
        THEN amount > 0
      WHEN type = 'stake' THEN amount < 0
      WHEN type = 'adjustment' THEN amount <> 0
      ELSE false
    END
  ),
  CONSTRAINT coins_ledger_adjustment_note CHECK (
    type <> 'adjustment' OR (note IS NOT NULL AND btrim(note) <> '')
  ),
  CONSTRAINT coins_ledger_reference_unique UNIQUE (user_id, type, reference_id)
);

CREATE INDEX coins_ledger_user_id_id_idx ON public.coins_ledger (user_id, id DESC);

ALTER TABLE public.coins_ledger ENABLE ROW LEVEL SECURITY;

CREATE POLICY coins_ledger_select ON public.coins_ledger
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));

REVOKE ALL ON TABLE public.coins_ledger FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON TABLE public.coins_ledger TO authenticated, service_role;

-- The service key must not bypass the ledger either.
REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON TABLE public.user_stats FROM service_role;

-- ---------------------------------------------------------------------------
-- Opening entries for existing balances
-- ---------------------------------------------------------------------------
DO $$
BEGIN
  LOCK TABLE public.user_stats IN SHARE ROW EXCLUSIVE MODE;

  INSERT INTO public.coins_ledger (user_id, type, amount, balance_after, reference_id)
  SELECT user_id, 'opening_balance', tippcoins, tippcoins, 'opening_balance'
    FROM public.user_stats
   WHERE tippcoins > 0;
END;
$$;

-- ---------------------------------------------------------------------------
-- Guards
-- ---------------------------------------------------------------------------

-- Rows are final. The only delete allowed is the cascade of an account deletion.
CREATE FUNCTION public.guard_coins_ledger_rewrite()
  RETURNS trigger
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path = ''
AS $$
BEGIN
  IF TG_OP = 'DELETE'
     AND NOT EXISTS (SELECT 1 FROM auth.users WHERE id = OLD.user_id) THEN
    RETURN OLD;
  END IF;
  RAISE EXCEPTION 'coins_ledger is append-only' USING ERRCODE = 'insufficient_privilege';
END;
$$;

CREATE TRIGGER coins_ledger_append_only
  BEFORE UPDATE OR DELETE ON public.coins_ledger
  FOR EACH ROW EXECUTE FUNCTION public.guard_coins_ledger_rewrite();

-- Checked at commit: the balance equals the balance_after of the newest row.
-- This also stops a manual balance edit on the dashboard.
CREATE FUNCTION public.check_balance_matches_ledger()
  RETURNS trigger
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path = ''
AS $$
DECLARE
  v_balance integer;
  v_ledger integer;
BEGIN
  SELECT tippcoins INTO v_balance FROM public.user_stats WHERE user_id = NEW.user_id;
  SELECT balance_after INTO v_ledger
    FROM public.coins_ledger
   WHERE user_id = NEW.user_id
   ORDER BY id DESC
   LIMIT 1;

  IF coalesce(v_balance, 0) <> coalesce(v_ledger, 0) THEN
    RAISE EXCEPTION 'balance (%) does not match the ledger (%); use post_coin_transaction()',
      coalesce(v_balance, 0), coalesce(v_ledger, 0)
      USING ERRCODE = 'integrity_constraint_violation';
  END IF;
  RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER user_stats_match_ledger
  AFTER INSERT OR UPDATE ON public.user_stats
  DEFERRABLE INITIALLY DEFERRED
  FOR EACH ROW EXECUTE FUNCTION public.check_balance_matches_ledger();

CREATE CONSTRAINT TRIGGER coins_ledger_match_balance
  AFTER INSERT ON public.coins_ledger
  DEFERRABLE INITIALLY DEFERRED
  FOR EACH ROW EXECUTE FUNCTION public.check_balance_matches_ledger();

-- ---------------------------------------------------------------------------
-- The single writer
-- ---------------------------------------------------------------------------

-- Returns {posted, entry_id, balance}. Repeating a call with the same reference
-- changes nothing and answers posted = false. Raises TC001 when the balance is
-- too low and TC002 when the reference was already used with another amount.
CREATE FUNCTION public.post_coin_transaction(
  p_user_id uuid,
  p_type text,
  p_amount integer,
  p_reference_id text,
  p_note text DEFAULT NULL
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path = ''
AS $$
DECLARE
  v_balance integer;
  v_existing public.coins_ledger;
  v_entry_id bigint;
BEGIN
  INSERT INTO public.user_stats (user_id)
    VALUES (p_user_id)
    ON CONFLICT (user_id) DO NOTHING;

  -- The row lock puts all movements of one user in order.
  SELECT tippcoins INTO STRICT v_balance
    FROM public.user_stats
   WHERE user_id = p_user_id
     FOR UPDATE;

  SELECT * INTO v_existing
    FROM public.coins_ledger
   WHERE user_id = p_user_id AND type = p_type AND reference_id = p_reference_id;

  IF FOUND THEN
    IF v_existing.amount <> p_amount THEN
      RAISE EXCEPTION 'reference % was already posted with amount %',
        p_reference_id, v_existing.amount
        USING ERRCODE = 'TC002';
    END IF;
    RETURN jsonb_build_object(
      'posted', false, 'entry_id', v_existing.id, 'balance', v_balance);
  END IF;

  IF v_balance::bigint + p_amount < 0 THEN
    RAISE EXCEPTION 'insufficient_balance'
      USING ERRCODE = 'TC001', DETAIL = format('balance=%s amount=%s', v_balance, p_amount);
  END IF;

  INSERT INTO public.coins_ledger (user_id, type, amount, balance_after, reference_id, note)
    VALUES (p_user_id, p_type, p_amount, v_balance + p_amount, p_reference_id, p_note)
    RETURNING id INTO v_entry_id;

  UPDATE public.user_stats
     SET tippcoins = v_balance + p_amount
   WHERE user_id = p_user_id;

  RETURN jsonb_build_object(
    'posted', true, 'entry_id', v_entry_id, 'balance', v_balance + p_amount);
END;
$$;

-- Manual correction from the dashboard. The user sees the reason and is notified.
CREATE FUNCTION public.admin_adjust_tippcoins(
  p_user_id uuid,
  p_amount integer,
  p_reason text,
  p_reference_id text DEFAULT gen_random_uuid()::text
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path = ''
AS $$
DECLARE
  v_result jsonb;
BEGIN
  v_result := public.post_coin_transaction(
    p_user_id, 'adjustment', p_amount, p_reference_id, p_reason);

  IF (v_result ->> 'posted')::boolean THEN
    INSERT INTO public.user_events (user_id, type, code, amount, payload)
      VALUES (
        p_user_id,
        CASE WHEN p_amount > 0 THEN 'tippcoin_credit' ELSE 'tippcoin_debit' END,
        'adjustment',
        abs(p_amount),
        jsonb_build_object('source', 'admin', 'reason', p_reason)
      );
  END IF;

  RETURN v_result;
END;
$$;

REVOKE ALL ON FUNCTION public.guard_coins_ledger_rewrite() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.check_balance_matches_ledger() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.post_coin_transaction(uuid, text, integer, text, text)
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.admin_adjust_tippcoins(uuid, integer, text, text)
  FROM PUBLIC, anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Bonus RPCs write through the ledger
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.grant_signup_bonus_if_eligible()
  RETURNS jsonb
  SECURITY DEFINER
  LANGUAGE plpgsql
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_amount integer;
  v_enabled boolean;
  v_grant_id uuid;
  v_nickname text;
  v_avatar_key text;
  v_allowed boolean;
BEGIN
  PERFORM set_config('search_path', 'pg_catalog, public, auth', true);

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('granted', false, 'amount', 0, 'reason', 'not_authenticated');
  END IF;

  IF NOT pg_try_advisory_xact_lock(hashtext('bonus_rpc_signup'), hashtext(v_user_id::text)) THEN
    RETURN jsonb_build_object('granted', false, 'amount', 0, 'reason', 'rate_limited');
  END IF;

  v_allowed := public.consume_bonus_rpc_token(v_user_id, 'signup_bonus_rpc', 10, 5);
  IF NOT v_allowed THEN
    RETURN jsonb_build_object('granted', false, 'amount', 0, 'reason', 'rate_limited');
  END IF;

  IF NOT public.is_email_verified(v_user_id) THEN
    RETURN jsonb_build_object('granted', false, 'amount', 0, 'reason', 'not_verified');
  END IF;

  SELECT nickname, avatar_key
    INTO v_nickname, v_avatar_key
    FROM public.profiles
   WHERE id = v_user_id;

  IF v_nickname IS NULL OR btrim(v_nickname) = '' OR
     v_avatar_key IS NULL OR btrim(v_avatar_key) = '' THEN
    RETURN jsonb_build_object('granted', false, 'amount', 0, 'reason', 'profile_incomplete');
  END IF;

  SELECT amount, enabled INTO v_amount, v_enabled
    FROM public.reward_definitions
   WHERE code = 'signup_bonus';

  IF v_amount IS NULL THEN
    RETURN jsonb_build_object('granted', false, 'amount', 0, 'reason', 'disabled');
  END IF;

  -- A zero amount must not use up the one-time grant.
  IF NOT v_enabled OR v_amount <= 0 THEN
    RETURN jsonb_build_object('granted', false, 'amount', v_amount, 'reason', 'disabled');
  END IF;

  INSERT INTO public.reward_grants (user_id, code, amount, reason)
    VALUES (v_user_id, 'signup_bonus', v_amount, 'signup_bonus_rpc')
    ON CONFLICT (user_id, code) WHERE code = 'signup_bonus' DO NOTHING
    RETURNING id INTO v_grant_id;

  IF v_grant_id IS NULL THEN
    RETURN jsonb_build_object('granted', false, 'amount', v_amount, 'reason', 'already_granted');
  END IF;

  PERFORM public.post_coin_transaction(v_user_id, 'signup_bonus', v_amount, 'signup_bonus');

  INSERT INTO public.user_events (user_id, type, code, amount, payload)
    VALUES (v_user_id, 'tippcoin_credit', 'signup_bonus', v_amount,
            jsonb_build_object('source', 'rpc', 'grant_code', 'signup_bonus'));

  RETURN jsonb_build_object('granted', true, 'amount', v_amount, 'reason', 'granted');
END;
$$;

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
  v_grant_day date := (now() AT TIME ZONE 'UTC')::date;
  v_next_eligible_at timestamptz := (date_trunc('day', now() AT TIME ZONE 'UTC') + interval '1 day') AT TIME ZONE 'UTC';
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
