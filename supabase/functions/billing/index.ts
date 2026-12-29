// The membership: payment pages, news from Stripe and cancellations.
// See docs/core_logic/membership.md

// Named in full: a self-hosted server does not read this function's deno.json.
// deno-lint-ignore no-import-prefix
import { createClient } from "npm:@supabase/supabase-js@2.121.0";

import { Billing, type BillingStore, Refusal } from "./billing.ts";
import { Invoices, type InvoiceStore } from "./invoices.ts";
import { isSignedByStripe, type Stripe, StripeClient } from "./stripe.ts";
import { SzamlazzClient } from "./szamlazz.ts";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST",
};

function env(name: string): string {
  return Deno.env.get(name)?.trim() ?? "";
}

const client = createClient(
  env("SUPABASE_URL"),
  env("SUPABASE_SERVICE_ROLE_KEY"),
  { auth: { persistSession: false } },
);

async function rpc(name: string, params: Record<string, unknown> = {}) {
  const { data, error } = await client.rpc(name, params);
  if (error) throw new Error(`Database: ${error.message}`);
  return data;
}

const store: BillingStore = {
  startPayment: (userId, isAbroad) =>
    rpc("start_membership_payment", {
      p_user_id: userId,
      p_is_abroad: isAbroad,
    }),
  saveSession: (userId, sessionId) =>
    rpc("save_payment_session", { p_user_id: userId, p_session_id: sessionId }),
  getCustomer: (userId) => rpc("get_billing_customer", { p_user_id: userId }),
  apply: (membership) =>
    rpc("apply_membership", {
      p_subscription_id: membership.subscriptionId,
      p_user_id: membership.userId,
      p_customer_id: membership.customerId,
      p_status: membership.status,
      p_interval: membership.interval,
      p_started_at: membership.startedAt,
      p_period_start: membership.periodStart,
      p_period_end: membership.periodEnd,
      p_ends_at: membership.endsAt,
      p_is_abroad: membership.isAbroad,
    }),
  getCancellations: () => rpc("get_subscription_cancellations"),
  finishCancellation: (subscriptionId) =>
    rpc("finish_subscription_cancellation", {
      p_subscription_id: subscriptionId,
    }),
  requestInvoice: (stripeInvoiceId, isLive, reason) =>
    rpc("request_membership_invoice", {
      p_stripe_invoice_id: stripeInvoiceId,
      p_is_live: isLive,
      p_reversal_reason: reason ?? null,
    }),
};

const createInvoiceStore = (isLive: boolean): InvoiceStore => ({
  claim: () => rpc("claim_membership_invoices", { p_is_live: isLive }),
  save: (id, { number, reversalNumber, heldReason }) =>
    rpc("save_membership_invoice", {
      p_stripe_invoice_id: id,
      p_invoice_number: number ?? null,
      p_reversal_number: reversalNumber ?? null,
      p_held_reason: heldReason ?? null,
    }),
});

/**
 * Null while the key is missing: the invoices wait in the database. A key of the
 * real Szamlazz.hu account handles only real payments, any other only test ones.
 */
function createInvoices(stripe: Stripe): Invoices | null {
  const key = env("SZAMLAZZ_AGENT_KEY");
  if (!key) return null;
  return new Invoices(
    stripe,
    new SzamlazzClient(key),
    createInvoiceStore(env("SZAMLAZZ_LIVE") === "true"),
  );
}

/** Null while the keys are missing, or are of the live account without a yes. */
function createBilling() {
  const key = env("STRIPE_SECRET_KEY");
  const siteUrl = env("SITE_URL").replace(/\/+$/, "");
  if (!key || !siteUrl) return null;
  if (!/^[sr]k_test_/.test(key) && env("STRIPE_LIVE") !== "true") {
    console.error("A live Stripe key needs STRIPE_LIVE=true");
    return null;
  }
  const stripe = new StripeClient(key);
  return {
    billing: new Billing(stripe, store, siteUrl),
    invoices: createInvoices(stripe),
  };
}

async function sameSecret(given: string, expected: string): Promise<boolean> {
  const digest = async (text: string) =>
    new Uint8Array(
      await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text)),
    );
  const [a, b] = await Promise.all([digest(given), digest(expected)]);
  return a.reduce((diff, byte, i) => diff | (byte ^ b[i]), 0) === 0;
}

const answer = (body: unknown, status = 200) =>
  Response.json(body, { status, headers: CORS });

async function handleNews(billing: Billing, request: Request, header: string) {
  const payload = await request.text();
  const secret = env("STRIPE_WEBHOOK_SECRET");
  if (!secret) return answer({ error: "not_configured" }, 503);
  if (!await isSignedByStripe(payload, header, secret)) {
    return answer({ error: "bad_signature" }, 400);
  }
  const event = JSON.parse(payload);
  const subscriptionId = await billing.handleEvent(event);
  console.log("billing", event.type, subscriptionId ?? "ignored");
  return answer({ received: true });
}

async function handleUser(billing: Billing, request: Request) {
  const token = (request.headers.get("authorization") ?? "")
    .replace(/^Bearer\s+/i, "");
  const { data } = await client.auth.getUser(token);
  if (!data.user) return answer({ error: "unauthorized" }, 401);
  const user = { id: data.user.id, email: data.user.email };

  const body = await request.json().catch(() => null);
  const locale = body?.locale === "hu" ? "hu" : "en";
  switch (body?.action) {
    case "prices":
      return answer(await billing.prices());
    case "pay":
      if (
        !["hu", "abroad"].includes(body.market) ||
        !["month", "year"].includes(body.interval) || body.consent !== true
      ) break;
      return answer({
        url: await billing.pay(user, {
          market: body.market,
          interval: body.interval,
          locale,
        }),
      });
    case "manage":
      return answer({ url: await billing.manage(user.id, locale) });
    case "refresh":
      await billing.refresh(user.id);
      return answer({ done: true });
    case "withdraw":
      await billing.withdraw(user.id);
      return answer({ done: true });
  }
  return answer({ error: "invalid_request" }, 400);
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: CORS });
  }
  if (request.method !== "POST") {
    return answer({ error: "method_not_allowed" }, 405);
  }
  const created = createBilling();
  if (!created) return answer({ error: "not_configured" }, 503);
  const { billing, invoices } = created;
  try {
    const signature = request.headers.get("stripe-signature");
    if (signature !== null) {
      return await handleNews(billing, request, signature);
    }
    const secret = request.headers.get("x-billing-secret");
    if (secret !== null) {
      const expected = env("BILLING_SECRET");
      if (!expected || !await sameSecret(secret, expected)) {
        return answer({ error: "unauthorized" }, 401);
      }
      return answer({
        cancellations: await billing.runCancellations(),
        invoices: await invoices?.run() ?? null,
      });
    }
    return await handleUser(billing, request);
  } catch (error) {
    if (error instanceof Refusal) {
      return answer({ error: error.message }, 409);
    }
    console.error(
      "billing failed:",
      error instanceof Error ? error.message : String(error),
    );
    return answer({ error: "failed" }, 500);
  }
});
