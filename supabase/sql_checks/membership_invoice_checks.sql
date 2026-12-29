\echo 'membership invoice checks starting...'

-- Everything runs in one transaction that is rolled back at the end.
BEGIN;

CREATE FUNCTION pg_temp.expect(p_name text, p_actual text, p_expected text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_actual IS DISTINCT FROM p_expected THEN
    RAISE EXCEPTION '%: expected %, got %', p_name, p_expected, p_actual;
  END IF;
END $$;
-- What a call of the Edge Function gets to do.
CREATE FUNCTION pg_temp.claimed(p_is_live boolean) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v_text text;
BEGIN
  SET LOCAL ROLE service_role;
  SELECT string_agg(concat_ws(' ', c.stripe_invoice_id, coalesce(c.invoice_number, '-'), c.reversal_reason), ', '
                    ORDER BY c.stripe_invoice_id)
    INTO v_text FROM public.claim_membership_invoices(p_is_live) c;
  RESET ROLE;
  RETURN v_text;
END $$;

DO $$
BEGIN
  PERFORM public.request_membership_invoice('in_test', false);
  -- The same news again changes nothing.
  PERFORM public.request_membership_invoice('in_test', false);
  PERFORM public.request_membership_invoice('in_real', true);

  -- A test payment is never handed out with the real ones.
  PERFORM pg_temp.expect('real', pg_temp.claimed(true), 'in_real -');
  PERFORM pg_temp.expect('test', pg_temp.claimed(false), 'in_test -');
  -- Somebody is working on it.
  PERFORM pg_temp.expect('claimed', pg_temp.claimed(false), NULL);
  UPDATE public.membership_invoices SET claimed_at = now() - interval '11 minutes' WHERE stripe_invoice_id = 'in_test';
  PERFORM pg_temp.expect('lost', pg_temp.claimed(false), 'in_test -');

  PERFORM public.save_membership_invoice('in_test', 'T-1', NULL, NULL);
  PERFORM pg_temp.expect('made', pg_temp.claimed(false), NULL);

  -- The money goes back; the first reason stays.
  PERFORM public.request_membership_invoice('in_test', false, 'withdrawal');
  PERFORM public.request_membership_invoice('in_test', false, 'refund');
  PERFORM pg_temp.expect('to cancel', pg_temp.claimed(false), 'in_test T-1 withdrawal');
  PERFORM public.save_membership_invoice('in_test', 'T-1', NULL, 'reversal_unknown');
  PERFORM pg_temp.expect('held', pg_temp.claimed(false), NULL);
  -- A person looked at it.
  UPDATE public.membership_invoices SET held_reason = NULL WHERE stripe_invoice_id = 'in_test';
  PERFORM pg_temp.expect('released', pg_temp.claimed(false), 'in_test T-1 withdrawal');
  PERFORM public.save_membership_invoice('in_test', 'T-1', 'T-2', NULL);
  PERFORM pg_temp.expect('cancelled', pg_temp.claimed(false), NULL);

  -- Given back before its invoice was made.
  PERFORM public.request_membership_invoice('in_early', false, 'refund');
  PERFORM public.request_membership_invoice('in_early', false);
  PERFORM pg_temp.expect('early', pg_temp.claimed(false), 'in_early - refund');

  PERFORM pg_temp.expect('players',
    has_table_privilege('authenticated', 'public.membership_invoices', 'select')::text
    || has_function_privilege('authenticated', 'public.claim_membership_invoices(boolean)', 'execute')::text
    || has_function_privilege('anon', 'public.request_membership_invoice(text, boolean, text)', 'execute')::text,
    'falsefalsefalse');
END $$;

ROLLBACK;
\echo 'membership invoice checks passed'
