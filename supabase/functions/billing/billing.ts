// What the membership does with Stripe. See docs/core_logic/membership.md

import type { ReversalReason } from "./invoices.ts";
import {
  type Params,
  type Stripe,
  StripeError,
  type StripeObject,
} from "./stripe.ts";

/** The prices are changed at Stripe: whichever has this lookup key is sold. */
const PRICE_KEYS = {
  hu: { month: "plusz_havi", year: "plusz_eves" },
  abroad: { month: "plus_monthly_eur", year: "plus_yearly_eur" },
} as const;

export type Market = keyof typeof PRICE_KEYS;
export type Interval = "month" | "year";

export interface Membership {
  subscriptionId: string;
  userId: string;
  customerId: string;
  status: string;
  interval: Interval;
  startedAt: string;
  periodStart: string;
  periodEnd: string;
  endsAt: string | null;
  isAbroad: boolean;
}

export interface Customer {
  customer_id: string | null;
  open_session_id: string | null;
}

export interface BillingStore {
  startPayment(userId: string, isAbroad: boolean): Promise<
    | { status: "ok" } & Customer
    | { status: "rejected"; reason: string }
  >;
  saveSession(userId: string, sessionId: string): Promise<void>;
  getCustomer(
    userId: string,
  ): Promise<Customer & { withdrawable_id: string | null }>;
  apply(membership: Membership): Promise<void>;
  getCancellations(): Promise<
    { subscription_id: string; is_refunded: boolean }[]
  >;
  finishCancellation(subscriptionId: string): Promise<void>;
  /** With a reason, the invoice has to be cancelled. */
  requestInvoice(
    stripeInvoiceId: string,
    isLive: boolean,
    reason?: ReversalReason,
  ): Promise<void>;
}

/** An answer the app has words for. */
export class Refusal extends Error {}

export interface User {
  id: string;
  email?: string;
}

const toTime = (seconds: number) => new Date(seconds * 1000).toISOString();

/** Null for a subscription that did not come from the app. */
export function toMembership(subscription: StripeObject): Membership | null {
  const userId = subscription.metadata?.user_id;
  const item = subscription.items?.data?.[0];
  if (!userId || !item) return null;
  // Cancelled at the end of the period: Stripe says it in either way.
  const endsAt = subscription.ended_at ?? subscription.cancel_at ??
    (subscription.cancel_at_period_end ? item.current_period_end : null);
  return {
    subscriptionId: subscription.id,
    userId,
    customerId: subscription.customer,
    status: subscription.status,
    interval: item.price.recurring.interval,
    startedAt: toTime(subscription.start_date),
    periodStart: toTime(item.current_period_start),
    periodEnd: toTime(item.current_period_end),
    endsAt: endsAt === null ? null : toTime(endsAt),
    isAbroad: subscription.metadata.market === "abroad",
  };
}

/** The subscription that an event is about, null for other events. */
export function subscriptionOf(event: StripeObject): string | null {
  const object = event.data?.object;
  switch (object?.object) {
    case "subscription":
      return object.id;
    case "checkout.session":
      return object.subscription ?? null;
    case "invoice":
      return object.parent?.subscription_details?.subscription ??
        object.subscription ?? null;
    default:
      return null;
  }
}

/** Abroad Stripe is the seller, and it sends the invoice too. */
const needsInvoice = (subscription: StripeObject) =>
  subscription.metadata?.market === "hu";

export class Billing {
  constructor(
    private readonly stripe: Stripe,
    private readonly store: BillingStore,
    /** Where the players use the app, without a slash at the end. */
    private readonly siteUrl: string,
  ) {}

  /** What the membership costs now, as Stripe has it. */
  async prices() {
    const keys = Object.values(PRICE_KEYS).flatMap((of) => Object.values(of));
    const { data } = await this.stripe.get("/prices", {
      lookup_keys: keys,
      active: true,
    });
    const list = (market: Market) =>
      Object.entries(PRICE_KEYS[market]).flatMap(([interval, key]) => {
        const price = data.find((p: StripeObject) => p.lookup_key === key);
        // Stripe counts forints in hundredths too.
        return price
          ? [{
            interval,
            amount: price.unit_amount / 100,
            currency: price.currency.toUpperCase(),
            id: price.id,
          }]
          : [];
      });
    return { hu: list("hu"), abroad: list("abroad") };
  }

  /** The address of a payment page. */
  async pay(
    user: User,
    order: { market: Market; interval: Interval; locale: string },
  ): Promise<string> {
    const isAbroad = order.market === "abroad";
    const start = await this.store.startPayment(user.id, isAbroad);
    if (start.status !== "ok") throw new Refusal(start.reason);

    const price = (await this.prices())[order.market]
      .find((one) => one.interval === order.interval);
    if (!price) throw new Refusal("not_available");

    // Only one page at a time, so that nobody pays twice.
    if (start.open_session_id) {
      try {
        await this.stripe.post(
          `/checkout/sessions/${start.open_session_id}/expire`,
          {},
        );
      } catch (error) {
        // Paid or expired already.
        if (!(error instanceof StripeError)) throw error;
      }
      // Paid a moment ago: the news of it may still be on the way.
      await this.refresh(user.id);
      const again = await this.store.startPayment(user.id, isAbroad);
      if (again.status !== "ok") throw new Refusal(again.reason);
      start.customer_id = again.customer_id;
    }

    const metadata = {
      user_id: user.id,
      market: order.market,
      // The app asks for it before it comes here.
      consent_at: new Date().toISOString(),
    };
    const params: Params = {
      mode: "subscription",
      line_items: [{ price: price.id, quantity: 1 }],
      client_reference_id: user.id,
      metadata,
      subscription_data: { metadata },
      locale: order.locale,
      success_url: `${this.siteUrl}/membership?paid=1`,
      cancel_url: `${this.siteUrl}/membership`,
      expires_at: Math.floor(Date.now() / 1000) + 3600,
      billing_address_collection: "required",
      ...(isAbroad
        // Stripe is the seller, so it decides about tax and currency.
        ? { managed_payments: { enabled: true } }
        : { adaptive_pricing: { enabled: false } }),
    };
    if (start.customer_id) {
      params.customer = start.customer_id;
      if (!isAbroad) params.customer_update = { address: "auto", name: "auto" };
    } else if (user.email) {
      params.customer_email = user.email;
    }
    const session = await this.stripe.post("/checkout/sessions", params);
    await this.store.saveSession(user.id, session.id);
    return session.url;
  }

  /** The address of the page where the member changes the card or cancels. */
  async manage(userId: string, locale: string): Promise<string> {
    const { customer_id } = await this.store.getCustomer(userId);
    if (!customer_id) throw new Refusal("not_member");
    const session = await this.stripe.post("/billing_portal/sessions", {
      customer: customer_id,
      locale,
      return_url: `${this.siteUrl}/membership`,
    });
    return session.url;
  }

  /** Reads the state from Stripe without waiting for its news. */
  async refresh(userId: string): Promise<void> {
    const { customer_id, open_session_id } = await this.store.getCustomer(
      userId,
    );
    if (open_session_id) {
      const session = await this.stripe.get(
        `/checkout/sessions/${open_session_id}`,
      );
      if (session.subscription) await this.sync(session.subscription);
    }
    if (customer_id) {
      const { data } = await this.stripe.get("/subscriptions", {
        customer: customer_id,
        status: "all",
        limit: 10,
      });
      for (const subscription of data) await this.#apply(subscription);
    }
  }

  /** Copies the present state, so the order of the news does not matter. */
  async sync(subscriptionId: string): Promise<StripeObject> {
    const subscription = await this.stripe.get(
      `/subscriptions/${subscriptionId}`,
    );
    await this.#apply(subscription);
    return subscription;
  }

  /** News from Stripe. The subscription it was about, null for other news. */
  async handleEvent(event: StripeObject): Promise<string | null> {
    const subscriptionId = subscriptionOf(event);
    if (!subscriptionId) return null;
    const subscription = await this.sync(subscriptionId);
    const { id, amount_paid, livemode } = event.data.object;
    if (
      event.type === "invoice.paid" && amount_paid > 0 &&
      needsInvoice(subscription)
    ) await this.store.requestInvoice(id, livemode);
    return subscriptionId;
  }

  /** The member changed their mind within 14 days: it ends, the money goes back. */
  async withdraw(userId: string): Promise<void> {
    const { withdrawable_id } = await this.store.getCustomer(userId);
    if (!withdrawable_id) throw new Refusal("too_late");
    await this.#stop(withdrawable_id, "withdrawal");
  }

  /** Stops what belongs to deleted accounts or was bought twice. */
  async runCancellations(): Promise<{ done: number; failed: number }> {
    const result = { done: 0, failed: 0 };
    for (const one of await this.store.getCancellations()) {
      try {
        await this.#stop(
          one.subscription_id,
          one.is_refunded ? "refund" : null,
        );
        await this.store.finishCancellation(one.subscription_id);
        result.done++;
      } catch (error) {
        // It stays in the queue, and the others go on.
        console.error(`Stopping ${one.subscription_id} failed:`, error);
        result.failed++;
      }
    }
    return result;
  }

  async #apply(subscription: StripeObject): Promise<void> {
    const membership = toMembership(subscription);
    if (membership) await this.store.apply(membership);
  }

  /** With a reason, the last payment goes back too. */
  async #stop(
    subscriptionId: string,
    refundReason: ReversalReason | null,
  ): Promise<void> {
    let subscription = await this.stripe.get(
      `/subscriptions/${subscriptionId}`,
      { expand: ["latest_invoice.payments"] },
    );
    // The money first: after a failure in between, a repeated call finishes it.
    if (refundReason) {
      const invoice = subscription.latest_invoice;
      const payments = invoice?.payments?.data ?? [];
      for (const { status, payment } of payments) {
        if (status !== "paid" || !payment?.payment_intent) continue;
        try {
          await this.stripe.post(
            "/refunds",
            { payment_intent: payment.payment_intent },
            `withdraw-${payment.payment_intent}`,
          );
        } catch (error) {
          const isDone = error instanceof StripeError &&
            error.code === "charge_already_refunded";
          if (!isDone) throw error;
        }
        if (needsInvoice(subscription)) {
          await this.store.requestInvoice(
            invoice.id,
            invoice.livemode,
            refundReason,
          );
        }
      }
    }
    if (!["canceled", "incomplete_expired"].includes(subscription.status)) {
      subscription = await this.stripe.delete(
        `/subscriptions/${subscriptionId}`,
      );
    }
    await this.#apply(subscription);
  }
}
