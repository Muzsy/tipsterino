import { assertEquals, assertRejects } from "@std/assert";

import {
  Billing,
  type BillingStore,
  type Membership,
  Refusal,
  subscriptionOf,
  toMembership,
} from "./billing.ts";
import {
  type Params,
  type Stripe,
  StripeError,
  type StripeObject,
} from "./stripe.ts";

const DAY = 86_400;
const START = 1_800_000_000;

function subscription(changes: StripeObject = {}): StripeObject {
  return {
    object: "subscription",
    id: "sub_1",
    customer: "cus_1",
    status: "active",
    start_date: START,
    ended_at: null,
    cancel_at: null,
    cancel_at_period_end: false,
    metadata: { user_id: "user-1", market: "hu" },
    items: {
      data: [{
        current_period_start: START,
        current_period_end: START + 30 * DAY,
        price: { recurring: { interval: "month" } },
      }],
    },
    latest_invoice: {
      id: "in_1",
      livemode: false,
      payments: {
        data: [{ status: "paid", payment: { payment_intent: "pi_1" } }],
      },
    },
    ...changes,
  };
}

/** Answers from a list of objects by path, and remembers what was changed. */
class FakeStripe implements Stripe {
  calls: [string, Params?][] = [];
  failing = new Map<string, Error>();
  objects: Record<string, StripeObject> = {
    "/prices": {
      data: [
        {
          lookup_key: "plusz_havi",
          id: "price_hu",
          unit_amount: 69000,
          currency: "huf",
        },
        {
          lookup_key: "plus_monthly_eur",
          id: "price_eur",
          unit_amount: 249,
          currency: "eur",
        },
      ],
    },
    "/subscriptions/sub_1": subscription(),
    "/subscriptions": { data: [] },
  };

  get(path: string) {
    if (!(path in this.objects)) throw new Error(`unexpected ${path}`);
    return Promise.resolve(this.objects[path]);
  }

  post(path: string, params: Params) {
    this.calls.push([path, params]);
    const error = this.failing.get(path);
    if (error) return Promise.reject(error);
    return Promise.resolve({ id: "new_1", url: `https://stripe.test${path}` });
  }

  delete(path: string) {
    this.calls.push([`DELETE ${path}`]);
    return Promise.resolve(
      subscription({ status: "canceled", ended_at: START + DAY }),
    );
  }
}

class FakeStore implements BillingStore {
  start: Awaited<ReturnType<BillingStore["startPayment"]>> = {
    status: "ok",
    customer_id: null,
    open_session_id: null,
  };
  customer = {
    customer_id: null as string | null,
    open_session_id: null as string | null,
    withdrawable_id: null as string | null,
  };
  applied: Membership[] = [];
  sessions: string[] = [];
  cancellations: { subscription_id: string; is_refunded: boolean }[] = [];
  finished: string[] = [];
  invoices: unknown[][] = [];

  startPayment = () => Promise.resolve(this.start);
  saveSession = (_: string, id: string) => {
    this.sessions.push(id);
    return Promise.resolve();
  };
  getCustomer = () => Promise.resolve(this.customer);
  apply = (membership: Membership) => {
    this.applied.push(membership);
    return Promise.resolve();
  };
  getCancellations = () => Promise.resolve(this.cancellations);
  finishCancellation = (id: string) => {
    this.finished.push(id);
    return Promise.resolve();
  };
  requestInvoice = (...request: unknown[]) => {
    this.invoices.push(request);
    return Promise.resolve();
  };
}

function create() {
  const stripe = new FakeStripe();
  const store = new FakeStore();
  return { stripe, store, billing: new Billing(stripe, store, "https://t.hu") };
}

const user = { id: "user-1", email: "a@example.com" };

Deno.test("shows the prices that Stripe has", async () => {
  const { billing } = create();
  assertEquals(await billing.prices(), {
    hu: [{ interval: "month", amount: 690, currency: "HUF", id: "price_hu" }],
    abroad: [
      { interval: "month", amount: 2.49, currency: "EUR", id: "price_eur" },
    ],
  });
});

Deno.test("opens a plain payment page in Hungary", async () => {
  const { stripe, store, billing } = create();
  const url = await billing.pay(user, {
    market: "hu",
    interval: "month",
    locale: "hu",
  });
  assertEquals(url, "https://stripe.test/checkout/sessions");
  const params = stripe.calls[0][1]!;
  assertEquals(params.line_items, [{ price: "price_hu", quantity: 1 }]);
  assertEquals(params.customer_email, "a@example.com");
  assertEquals(params.managed_payments, undefined);
  assertEquals(params.adaptive_pricing, { enabled: false });
  assertEquals(
    (params.subscription_data as StripeObject).metadata.user_id,
    "user-1",
  );
  assertEquals(store.sessions, ["new_1"]);
});

Deno.test("lets Stripe sell abroad, without what it does not accept", async () => {
  const { stripe, store, billing } = create();
  store.start = { status: "ok", customer_id: "cus_1", open_session_id: null };
  await billing.pay(user, {
    market: "abroad",
    interval: "month",
    locale: "en",
  });
  const params = stripe.calls[0][1]!;
  assertEquals(params.managed_payments, { enabled: true });
  assertEquals(params.customer, "cus_1");
  assertEquals(params.customer_email, undefined);
  assertEquals(params.adaptive_pricing, undefined);
  assertEquals(params.customer_update, undefined);
});

Deno.test("sells nothing without a price or a yes of the server", async () => {
  const { stripe, store, billing } = create();
  await assertRejects(
    () => billing.pay(user, { market: "hu", interval: "year", locale: "hu" }),
    Refusal,
    "not_available",
  );
  store.start = { status: "rejected", reason: "already_member" };
  await assertRejects(
    () => billing.pay(user, { market: "hu", interval: "month", locale: "hu" }),
    Refusal,
    "already_member",
  );
  assertEquals(stripe.calls, []);
});

Deno.test("closes the earlier page, and sees if it was paid", async () => {
  const { stripe, store, billing } = create();
  store.start = { status: "ok", customer_id: null, open_session_id: "cs_1" };
  store.customer.open_session_id = "cs_1";
  stripe.objects["/checkout/sessions/cs_1"] = { subscription: "sub_1" };
  stripe.failing.set(
    "/checkout/sessions/cs_1/expire",
    new StripeError("already complete", null),
  );
  await billing.pay(user, { market: "hu", interval: "month", locale: "hu" });
  assertEquals(stripe.calls.map(([path]) => path), [
    "/checkout/sessions/cs_1/expire",
    "/checkout/sessions",
  ]);
  assertEquals(store.applied.length, 1);
});

Deno.test("reads the end of a cancelled subscription in either form", () => {
  assertEquals(toMembership(subscription())!.endsAt, null);
  const end = new Date((START + 30 * DAY) * 1000).toISOString();
  assertEquals(
    toMembership(subscription({ cancel_at_period_end: true }))!.endsAt,
    end,
  );
  assertEquals(
    toMembership(subscription({ cancel_at: START + 30 * DAY }))!.endsAt,
    end,
  );
  // Made by hand at Stripe: nobody of the app.
  assertEquals(toMembership(subscription({ metadata: {} })), null);
});

Deno.test("finds the subscription behind the news", () => {
  const of = (object: StripeObject) => subscriptionOf({ data: { object } });
  assertEquals(of({ object: "subscription", id: "sub_1" }), "sub_1");
  assertEquals(
    of({ object: "checkout.session", subscription: "sub_1" }),
    "sub_1",
  );
  assertEquals(
    of({
      object: "invoice",
      parent: { subscription_details: { subscription: "sub_1" } },
    }),
    "sub_1",
  );
  assertEquals(of({ object: "charge", id: "ch_1" }), null);
});

Deno.test("a withdrawal gives the money back and ends it at once", async () => {
  const { stripe, store, billing } = create();
  await assertRejects(() => billing.withdraw("user-1"), Refusal, "too_late");
  store.customer.withdrawable_id = "sub_1";
  await billing.withdraw("user-1");
  assertEquals(stripe.calls, [
    ["/refunds", { payment_intent: "pi_1" }],
    ["DELETE /subscriptions/sub_1"],
  ]);
  assertEquals(store.applied.at(-1)!.status, "canceled");
  assertEquals(store.invoices, [["in_1", false, "withdrawal"]]);
});

Deno.test("a payment in Hungary needs an invoice, no other news does", async () => {
  const { stripe, store, billing } = create();
  const news = (type: string, amount_paid = 69000) =>
    billing.handleEvent({
      type,
      data: {
        object: {
          object: "invoice",
          id: "in_1",
          livemode: false,
          amount_paid,
          parent: { subscription_details: { subscription: "sub_1" } },
        },
      },
    });
  assertEquals(await news("invoice.payment_failed"), "sub_1");
  await news("invoice.paid", 0);
  assertEquals(store.invoices, []);
  await news("invoice.paid");
  assertEquals(store.invoices, [["in_1", false]]);
  // Every news brings the state of the membership.
  assertEquals(store.applied.length, 3);

  stripe.objects["/subscriptions/sub_1"] = subscription({
    metadata: { user_id: "user-1", market: "abroad" },
  });
  await news("invoice.paid");
  assertEquals(store.invoices.length, 1);
});

Deno.test("does not end it while the money cannot be given back", async () => {
  const { stripe, store, billing } = create();
  store.customer.withdrawable_id = "sub_1";
  stripe.failing.set("/refunds", new StripeError("no permission", null));
  await assertRejects(() => billing.withdraw("user-1"), StripeError);
  assertEquals(stripe.calls.length, 1);

  // Given back at Stripe before: only the end is missing.
  stripe.failing.set(
    "/refunds",
    new StripeError("again", "charge_already_refunded"),
  );
  await billing.withdraw("user-1");
  assertEquals(stripe.calls.at(-1), ["DELETE /subscriptions/sub_1"]);
});

Deno.test("stops deleted accounts without a refund, a failure waits", async () => {
  const { stripe, store, billing } = create();
  store.cancellations = [
    { subscription_id: "sub_gone", is_refunded: false },
    { subscription_id: "sub_1", is_refunded: false },
  ];
  assertEquals(await billing.runCancellations(), { done: 1, failed: 1 });
  assertEquals(store.finished, ["sub_1"]);
  assertEquals(stripe.calls, [["DELETE /subscriptions/sub_1"]]);
  assertEquals(store.invoices, []);

  // Bought twice: the money goes back, so its invoice is cancelled.
  store.cancellations = [{ subscription_id: "sub_1", is_refunded: true }];
  await billing.runCancellations();
  assertEquals(store.invoices, [["in_1", false, "refund"]]);
});
