import { assertEquals, assertStringIncludes } from "@std/assert";

import { dayOf, Invoices, type OpenInvoice } from "./invoices.ts";
import type { StripeObject } from "./stripe.ts";
import {
  type InvoiceOrder,
  type Invoicing,
  type Reversal,
  SzamlazzError,
} from "./szamlazz.ts";

const PAID = Date.UTC(2026, 11, 29, 23, 30) / 1000; // the 30th in Hungary
const NOW = new Date("2026-12-30T09:00:00Z");

function stripeInvoice(changes: StripeObject = {}): StripeObject {
  return {
    id: "in_1",
    currency: "huf",
    amount_paid: 69000,
    customer_name: "Teszt Elek",
    customer_email: "elek@example.com",
    customer_address: {
      country: "HU",
      postal_code: "1111",
      city: "Budapest",
      line1: "Fő utca 1.",
      line2: null,
    },
    status_transitions: { paid_at: PAID },
    lines: {
      data: [{ period: { start: PAID, end: PAID + 31 * 86_400 } }],
    },
    ...changes,
  };
}

class FakeInvoicing implements Invoicing {
  existing: string | null = null;
  failure: Error | null = null;
  orders: InvoiceOrder[] = [];
  reversals: Reversal[] = [];
  find = () => Promise.resolve(this.existing);
  create = (order: InvoiceOrder) => {
    if (this.failure) return Promise.reject(this.failure);
    this.orders.push(order);
    return Promise.resolve("T-1");
  };
  reverse = (reversal: Reversal) => {
    if (this.failure) return Promise.reject(this.failure);
    this.reversals.push(reversal);
    return Promise.resolve("T-2");
  };
}

function create(changes: Partial<OpenInvoice> = {}, stripe = stripeInvoice()) {
  const invoicing = new FakeInvoicing();
  const saved: unknown[] = [];
  const invoices = new Invoices(
    {
      get: () => Promise.resolve(stripe),
      post: () => Promise.reject(new Error("unexpected")),
      delete: () => Promise.reject(new Error("unexpected")),
    },
    invoicing,
    {
      claim: () =>
        Promise.resolve([{
          stripe_invoice_id: "in_1",
          invoice_number: null,
          reversal_reason: null,
          ...changes,
        }]),
      save: (_, result) => {
        saved.push(result);
        return Promise.resolve();
      },
    },
    () => NOW,
  );
  return { invoicing, saved, invoices };
}

Deno.test("the day is that of Hungary", () => {
  assertEquals(dayOf(PAID), "2026-12-30");
});

Deno.test("makes an invoice of what was paid", async () => {
  const { invoicing, saved, invoices } = create();
  assertEquals(await invoices.run(), { done: 1, failed: 0 });
  const { email: _, ...order } = invoicing.orders[0];
  assertEquals(order, {
    externalId: "in_1",
    issuedOn: "2026-12-30",
    paidOn: "2026-12-30",
    item: "Tipsterino klubtagság (2026. 12. 30. – 2027. 01. 30.)",
    amount: 690,
    buyer: {
      name: "Teszt Elek",
      email: "elek@example.com",
      postalCode: "1111",
      city: "Budapest",
      address: "Fő utca 1.",
    },
  });
  assertEquals(saved, [{ number: "T-1" }]);
});

Deno.test("does not make a second one after a lost answer", async () => {
  const { invoicing, saved, invoices } = create();
  invoicing.existing = "T-1";
  await invoices.run();
  assertEquals(invoicing.orders, []);
  assertEquals(saved, [{ number: "T-1" }]);
});

Deno.test("a failure stays open for the next time", async () => {
  const { invoicing, saved, invoices } = create();
  invoicing.failure = new Error("timeout");
  assertEquals(await invoices.run(), { done: 0, failed: 1 });
  assertEquals(saved, []);
});

Deno.test("cancels the invoice of a withdrawal, and confirms it", async () => {
  const { invoicing, saved, invoices } = create({
    invoice_number: "T-1",
    reversal_reason: "withdrawal",
  });
  await invoices.run();
  assertEquals(invoicing.orders, []);
  assertEquals(invoicing.reversals[0].invoiceNumber, "T-1");
  assertEquals(invoicing.reversals[0].buyerEmail, "elek@example.com");
  assertStringIncludes(
    invoicing.reversals[0].email.text,
    "Megkaptuk az elállásodat",
  );
  assertStringIncludes(invoicing.reversals[0].email.text, "690 Ft-ot");
  assertEquals(saved, [{ number: "T-1", reversalNumber: "T-2" }]);
});

Deno.test("given back before the invoice was made: both are made", async () => {
  const { invoicing, saved, invoices } = create({ reversal_reason: "refund" });
  await invoices.run();
  assertEquals(invoicing.orders.length, 1);
  assertEquals(saved, [{ number: "T-1", reversalNumber: "T-2" }]);
});

Deno.test("an unsure cancellation is not repeated by itself", async () => {
  for (
    const [failure, heldReason] of [
      [new Error("timeout"), "reversal_unknown"],
      [new SzamlazzError("no", "57"), "reversal_refused_57"],
    ] as const
  ) {
    const { invoicing, saved, invoices } = create({
      invoice_number: "T-1",
      reversal_reason: "refund",
    });
    invoicing.failure = failure;
    assertEquals(await invoices.run(), { done: 0, failed: 1 });
    assertEquals(saved, [{ number: "T-1", heldReason }]);
  }
});

Deno.test("leaves to a person what it cannot decide", async () => {
  const address = stripeInvoice().customer_address;
  for (
    const [changes, heldReason] of [
      [{ customer_address: { ...address, country: "DE" } }, "foreign_address"],
      [{ customer_address: { ...address, city: null } }, "incomplete_buyer"],
      [{ customer_name: null }, "incomplete_buyer"],
      [{ currency: "eur" }, "not_huf"],
    ] as const
  ) {
    const { invoicing, saved, invoices } = create({}, stripeInvoice(changes));
    await invoices.run();
    assertEquals(invoicing.orders, []);
    assertEquals(saved, [{ heldReason }]);
  }
});
