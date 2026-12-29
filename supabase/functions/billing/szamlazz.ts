// The three calls of Szamlazz.hu (Számla Agent) that the membership needs.
// https://docs.szamlazz.hu/agent/

const API = "https://www.szamlazz.hu/szamla/";
/** Szamlazz.hu has no invoice with this identifier. */
const NOT_FOUND = "7";

/** Szamlazz.hu answered, and said no. Any other error leaves it unknown. */
export class SzamlazzError extends Error {
  constructor(message: string, readonly code: string) {
    super(message);
  }
}

export interface InvoiceOrder {
  /** Finds the invoice again, so that a repeated try does not make a second one. */
  externalId: string;
  /** Days as 2027-01-29. */
  issuedOn: string;
  paidOn: string;
  item: string;
  /** Whole forints. */
  amount: number;
  buyer: {
    name: string;
    email: string;
    postalCode: string;
    city: string;
    address: string;
  };
  email: { subject: string; text: string };
}

export interface Reversal {
  invoiceNumber: string;
  issuedOn: string;
  buyerEmail: string;
  email: { subject: string; text: string };
}

export interface Invoicing {
  find(externalId: string): Promise<string | null>;
  /** The number of the new invoice. */
  create(order: InvoiceOrder): Promise<string>;
  /** The number of the invoice that cancels the other one. */
  reverse(reversal: Reversal): Promise<string>;
}

type Field = [name: string, value: string | number | boolean | Field[]];

const escape = (text: string) =>
  text
    // Characters that XML does not know at all.
    // deno-lint-ignore no-control-regex
    .replace(/[\x00-\x08\x0b\x0c\x0e-\x1f]/g, "")
    .replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");

const write = (fields: Field[]): string =>
  fields.map(([name, value]) =>
    `<${name}>${
      Array.isArray(value) ? write(value) : escape(String(value))
    }</${name}>`
  ).join("");

const document = (root: string, fields: Field[]) =>
  `<?xml version="1.0" encoding="UTF-8"?>` +
  `<${root} xmlns="http://www.szamlazz.hu/${root}">${write(fields)}</${root}>`;

const read = (xml: string, name: string) =>
  xml.match(new RegExp(`<${name}>([^<]*)</${name}>`))?.[1].trim() || null;

export class SzamlazzClient implements Invoicing {
  constructor(
    private readonly agentKey: string,
    private readonly send: typeof fetch = fetch,
  ) {}

  async find(externalId: string): Promise<string | null> {
    try {
      const { body } = await this.#call(
        "action-szamla_agent_xml",
        document("xmlszamlaxml", [
          ["szamlaagentkulcs", this.agentKey],
          ["pdf", false],
          ["szamlaKulsoAzon", externalId],
        ]),
      );
      const number = read(body, "szamlaszam");
      if (!number) throw new Error("Szamlazz.hu: an answer without a number");
      return number;
    } catch (error) {
      if (error instanceof SzamlazzError && error.code === NOT_FOUND) {
        return null;
      }
      throw error;
    }
  }

  async create(order: InvoiceOrder): Promise<string> {
    const { buyer } = order;
    return await this.#issue(
      "action-xmlagentxmlfile",
      document("xmlszamla", [
        ["beallitasok", [
          ["szamlaagentkulcs", this.agentKey],
          ["eszamla", true],
          ["szamlaLetoltes", false],
          ["valaszVerzio", 2],
          ["szamlaKulsoAzon", order.externalId],
        ]],
        ["fejlec", [
          ["keltDatum", order.issuedOn],
          ["teljesitesDatum", order.paidOn],
          ["fizetesiHataridoDatum", order.issuedOn],
          ["fizmod", "Bankkártya"],
          ["penznem", "HUF"],
          ["szamlaNyelve", "hu"],
          ["rendelesSzam", order.externalId],
          ["fizetve", true],
        ]],
        ["elado", [
          ["emailTargy", order.email.subject],
          ["emailSzoveg", order.email.text],
        ]],
        ["vevo", [
          ["nev", buyer.name],
          ["irsz", buyer.postalCode],
          ["telepules", buyer.city],
          ["cim", buyer.address],
          ["email", buyer.email],
          ["sendEmail", true],
          // A private person, without a tax number.
          ["adoalany", -1],
        ]],
        ["tetelek", [
          ["tetel", [
            ["megnevezes", order.item],
            ["mennyiseg", 1],
            ["mennyisegiEgyseg", "db"],
            ["nettoEgysegar", order.amount],
            // The seller is exempt (alanyi adómentes), so there is no VAT in it.
            ["afakulcs", "AAM"],
            ["nettoErtek", order.amount],
            ["afaErtek", 0],
            ["bruttoErtek", order.amount],
          ]],
        ]],
      ]),
    );
  }

  async reverse(reversal: Reversal): Promise<string> {
    return await this.#issue(
      "action-szamla_agent_st",
      document("xmlszamlast", [
        ["beallitasok", [
          ["szamlaagentkulcs", this.agentKey],
          ["eszamla", true],
          ["szamlaLetoltes", false],
          ["valaszVerzio", 2],
        ]],
        ["fejlec", [
          ["szamlaszam", reversal.invoiceNumber],
          ["keltDatum", reversal.issuedOn],
        ]],
        ["elado", [
          ["emailTargy", reversal.email.subject],
          ["emailSzoveg", reversal.email.text],
        ]],
        ["vevo", [["email", reversal.buyerEmail]]],
      ]),
    );
  }

  async #issue(field: string, xml: string): Promise<string> {
    const { headers, body } = await this.#call(field, xml);
    const number = headers.get("szlahu_szamlaszam")?.trim() ||
      read(body, "szamlaszam");
    if (!number) throw new Error("Szamlazz.hu: an answer without a number");
    return number;
  }

  async #call(field: string, xml: string) {
    const form = new FormData();
    form.append(field, new Blob([xml], { type: "text/xml" }), "request.xml");
    const response = await this.send(API, {
      method: "POST",
      body: form,
      signal: AbortSignal.timeout(30_000),
    });
    const body = await response.text();
    const code = response.headers.get("szlahu_error_code") ??
      read(body, "hibakod");
    if (code) {
      // It may name the buyer, so only the code gets into the log.
      throw new SzamlazzError(`Szamlazz.hu said no: ${code}`, code.trim());
    }
    if (!response.ok) throw new Error(`Szamlazz.hu: ${response.status}`);
    return { headers: response.headers, body };
  }
}
