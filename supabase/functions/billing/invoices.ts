// Hungarian invoices of the membership. See docs/core_logic/membership.md

import type { Stripe, StripeObject } from "./stripe.ts";
import { type Invoicing, SzamlazzError } from "./szamlazz.ts";

export type ReversalReason = "withdrawal" | "refund";

export interface OpenInvoice {
  stripe_invoice_id: string;
  invoice_number: string | null;
  reversal_reason: ReversalReason | null;
}

export interface InvoiceStore {
  claim(): Promise<OpenInvoice[]>;
  save(
    id: string,
    result: { number?: string; reversalNumber?: string; heldReason?: string },
  ): Promise<void>;
}

/** The day in Hungary, as 2027-01-29. */
export const dayOf = (time: number | Date) =>
  new Intl.DateTimeFormat("sv-SE", { timeZone: "Europe/Budapest" })
    .format(typeof time === "number" ? time * 1000 : time);

const hungarianDay = (seconds: number) =>
  `${dayOf(seconds).replaceAll("-", ". ")}.`;

const GREETING = "Szia!\n\n";
const FAREWELL = "\n\nÜdv,\nTipsterino";

const INVOICE_EMAIL = {
  subject: "Tipsterino: a klubtagságod számlája",
  text: `${GREETING}Köszönjük, hogy klubtag vagy! ` +
    `Mellékeljük a befizetésed számláját.${FAREWELL}`,
};

/** For a withdrawal this e-mail is its confirmation too. */
function reversalEmail(reason: ReversalReason, amount: number) {
  const sum = `${new Intl.NumberFormat("hu-HU").format(amount)} Ft`;
  return reason === "withdrawal"
    ? {
      subject: "Tipsterino: megkaptuk az elállásodat",
      text: `${GREETING}Megkaptuk az elállásodat, a klubtagságod megszűnt. ` +
        `A teljes összeget, ${sum}-ot visszatérítettük arra a kártyára, ` +
        `amellyel fizettél; a bankodtól függően néhány nap, mire megérkezik. ` +
        `Mellékeljük a sztornó számlát.${FAREWELL}`,
    }
    : {
      subject: "Tipsterino: visszatérítettük a befizetésedet",
      text: `${GREETING}A befizetésedet, ${sum}-ot visszatérítettük arra a ` +
        `kártyára, amellyel fizettél; a bankodtól függően néhány nap, mire ` +
        `megérkezik. Mellékeljük a sztornó számlát.${FAREWELL}`,
    };
}

/** Why it cannot be invoiced without a person, null when it can. */
function obstacle(invoice: StripeObject): string | null {
  const address = invoice.customer_address;
  if (invoice.currency !== "huf") return "not_huf";
  // Which country's tax it is has to be decided by a person.
  if (address?.country !== "HU") return "foreign_address";
  const isComplete = invoice.customer_name && invoice.customer_email &&
    address.postal_code && address.city && address.line1;
  return isComplete ? null : "incomplete_buyer";
}

export class Invoices {
  constructor(
    private readonly stripe: Stripe,
    private readonly invoicing: Invoicing,
    private readonly store: InvoiceStore,
    private readonly now: () => Date = () => new Date(),
  ) {}

  /** Makes and cancels what is waiting for it. */
  async run(): Promise<{ done: number; failed: number }> {
    const result = { done: 0, failed: 0 };
    for (const one of await this.store.claim()) {
      try {
        await this.#handle(one);
        result.done++;
      } catch (error) {
        // It is tried again later, and the others go on.
        console.error(`Invoice of ${one.stripe_invoice_id} failed:`, error);
        result.failed++;
      }
    }
    return result;
  }

  async #handle(one: OpenInvoice): Promise<void> {
    const id = one.stripe_invoice_id;
    const invoice = await this.stripe.get(`/invoices/${id}`);
    const heldReason = obstacle(invoice);
    if (heldReason) return await this.store.save(id, { heldReason });

    const amount = invoice.amount_paid / 100;
    let number = one.invoice_number;
    if (!number) {
      // An earlier try may have made it without hearing the answer.
      number = await this.invoicing.find(id) ??
        await this.invoicing.create(this.#order(invoice, amount));
      // At once: whatever fails later, this one exists.
      if (!one.reversal_reason) return await this.store.save(id, { number });
    }
    if (!one.reversal_reason) return;

    try {
      const reversalNumber = await this.invoicing.reverse({
        invoiceNumber: number,
        issuedOn: dayOf(this.now()),
        buyerEmail: invoice.customer_email,
        email: reversalEmail(one.reversal_reason, amount),
      });
      await this.store.save(id, { number, reversalNumber });
    } catch (error) {
      // Szamlazz.hu cannot be asked whether it is cancelled already, so a second
      // try could do it twice.
      await this.store.save(id, {
        number,
        heldReason: error instanceof SzamlazzError
          ? `reversal_refused_${error.code}`
          : "reversal_unknown",
      });
      throw error;
    }
  }

  #order(invoice: StripeObject, amount: number) {
    const address = invoice.customer_address;
    const { period } = invoice.lines.data[0];
    return {
      externalId: invoice.id,
      issuedOn: dayOf(this.now()),
      paidOn: dayOf(invoice.status_transitions.paid_at),
      item: `Tipsterino klubtagság (${hungarianDay(period.start)} – ${
        hungarianDay(period.end)
      })`,
      amount,
      buyer: {
        name: invoice.customer_name,
        email: invoice.customer_email,
        postalCode: address.postal_code,
        city: address.city,
        address: [address.line1, address.line2].filter(Boolean).join(" "),
      },
      email: INVOICE_EMAIL,
    };
  }
}
