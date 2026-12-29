-- Hungarian invoices of the membership, made by the Edge Function "billing"
-- through Szamlazz.hu. See docs/core_logic/membership.md
--
-- Who bought is not stored here: Stripe and Szamlazz.hu know it. So the row can
-- stay when the account is deleted, as the invoice itself has to.
create table public.membership_invoices (
  stripe_invoice_id text primary key,
  -- Real money. Payments of the Stripe sandbox never get a real invoice.
  is_live boolean not null,
  invoice_number text,
  -- The money went back, so the invoice has to be cancelled too.
  reversal_reason text check (reversal_reason in ('withdrawal', 'refund')),
  reversal_number text,
  -- Waits for a person: the reason. Nothing is done with it until it is null again.
  held_reason text,
  claimed_at timestamptz,
  created_at timestamptz not null default now()
);
alter table public.membership_invoices enable row level security;
revoke all on table public.membership_invoices from public, anon, authenticated, service_role;

create function public.is_open_invoice(p_invoice public.membership_invoices)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select p_invoice.held_reason is null
     and (p_invoice.invoice_number is null
          or p_invoice.reversal_reason is not null and p_invoice.reversal_number is null);
$$;

-- A paid Stripe invoice needs an invoice, or with a reason, a cancelled one.
create function public.request_membership_invoice(
  p_stripe_invoice_id text, p_is_live boolean, p_reversal_reason text default null)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.membership_invoices as i (stripe_invoice_id, is_live, reversal_reason)
  values (p_stripe_invoice_id, p_is_live, p_reversal_reason)
  on conflict (stripe_invoice_id) do update
    set reversal_reason = excluded.reversal_reason
    where i.reversal_reason is null and excluded.reversal_reason is not null;
$$;

-- Hands out the open ones. Nobody else gets the same one for ten minutes, so two
-- calls at the same time cannot make two invoices.
create function public.claim_membership_invoices(p_is_live boolean)
returns table (stripe_invoice_id text, invoice_number text, reversal_reason text)
language sql
security definer
set search_path = ''
as $$
  update public.membership_invoices i
     set claimed_at = now()
   where i.stripe_invoice_id in (
           select o.stripe_invoice_id
             from public.membership_invoices o
            where o.is_live = p_is_live
              and public.is_open_invoice(o)
              and (o.claimed_at is null or o.claimed_at < now() - interval '10 minutes')
            order by o.created_at
            limit 5
              for update skip locked)
  returning i.stripe_invoice_id, i.invoice_number, i.reversal_reason;
$$;

create function public.save_membership_invoice(
  p_stripe_invoice_id text,
  p_invoice_number text,
  p_reversal_number text,
  p_held_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_text text;
begin
  update public.membership_invoices
     set invoice_number = coalesce(p_invoice_number, invoice_number),
         reversal_number = coalesce(p_reversal_number, reversal_number),
         held_reason = p_held_reason,
         claimed_at = null
   where stripe_invoice_id = p_stripe_invoice_id;

  if p_held_reason is not null then
    v_text := format('Tipsterino: invoice of %s waits for a person (%s). See membership_invoices.',
                     p_stripe_invoice_id, p_held_reason);
    raise warning '%', v_text;
    select decrypted_secret into v_url
      from vault.decrypted_secrets where name = 'settlement_alert_url';
    if v_url is not null then
      -- Slack reads "text", Discord reads "content".
      perform net.http_post(
        url := v_url,
        headers := '{"Content-Type": "application/json"}'::jsonb,
        body := jsonb_build_object('text', v_text, 'content', v_text));
    end if;
  end if;
end;
$$;

create trigger membership_invoices_start
  after insert or update of reversal_reason on public.membership_invoices
  for each statement execute function public.start_billing();

create or replace function public.retry_billing()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.subscription_cancellations)
    or exists (select 1 from public.membership_invoices i where public.is_open_invoice(i)) then
    perform public.trigger_billing();
  end if;
end;
$$;

revoke all on function
  public.is_open_invoice(public.membership_invoices),
  public.request_membership_invoice(text, boolean, text),
  public.claim_membership_invoices(boolean),
  public.save_membership_invoice(text, text, text, text)
  from public, anon, authenticated, service_role;
grant execute on function
  public.request_membership_invoice(text, boolean, text),
  public.claim_membership_invoices(boolean),
  public.save_membership_invoice(text, text, text, text)
  to service_role;
