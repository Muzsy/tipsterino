import { assertEquals, assertRejects, assertStringIncludes } from "@std/assert";

import { SzamlazzClient, SzamlazzError } from "./szamlazz.ts";

const order = {
  externalId: "in_1",
  issuedOn: "2026-12-30",
  paidOn: "2026-12-29",
  item: "Tipsterino klubtagság",
  amount: 690,
  buyer: {
    name: "Nagy & <Fia>",
    email: "a@example.com",
    postalCode: "1111",
    city: "Budapest",
    address: "Fő utca 1.",
  },
  email: { subject: "Számla", text: "Szia!" },
};

/** Remembers what was sent: the name of the form field and the XML in it. */
function create(response: () => Response) {
  const sent: [string, string][] = [];
  const client = new SzamlazzClient("key-1", async (_, init) => {
    for (const [name, file] of init!.body as FormData) {
      sent.push([name, await (file as File).text()]);
    }
    return response();
  });
  return { client, sent };
}

Deno.test("sends an invoice in the order of the schema", async () => {
  const { client, sent } = create(() =>
    new Response("<xmlszamlavalasz/>", {
      headers: { szlahu_szamlaszam: "T-1" },
    })
  );
  assertEquals(await client.create(order), "T-1");
  const [field, xml] = sent[0];
  assertEquals(field, "action-xmlagentxmlfile");
  assertEquals(
    [...xml.matchAll(/<([a-zA-Z]+)[ >]/g)].map(([, name]) => name),
    // deno-fmt-ignore
    [
      "xmlszamla",
      "beallitasok", "szamlaagentkulcs", "eszamla", "szamlaLetoltes",
      "valaszVerzio", "szamlaKulsoAzon",
      "fejlec", "keltDatum", "teljesitesDatum", "fizetesiHataridoDatum",
      "fizmod", "penznem", "szamlaNyelve", "rendelesSzam", "fizetve",
      "elado", "emailTargy", "emailSzoveg",
      "vevo", "nev", "irsz", "telepules", "cim", "email", "sendEmail",
      "adoalany",
      "tetelek", "tetel", "megnevezes", "mennyiseg", "mennyisegiEgyseg",
      "nettoEgysegar", "afakulcs", "nettoErtek", "afaErtek", "bruttoErtek",
    ],
  );
  assertStringIncludes(xml, "<nev>Nagy &amp; &lt;Fia&gt;</nev>");
  assertStringIncludes(xml, "<bruttoErtek>690</bruttoErtek>");
});

Deno.test("cancels an invoice by its number", async () => {
  const { client, sent } = create(() =>
    new Response(
      "<xmlszamlavalasz><sikeres>true</sikeres><szamlaszam>T-2</szamlaszam></xmlszamlavalasz>",
    )
  );
  const number = await client.reverse({
    invoiceNumber: "T-1",
    issuedOn: "2026-12-30",
    buyerEmail: "a@example.com",
    email: order.email,
  });
  assertEquals(number, "T-2");
  assertEquals(sent[0][0], "action-szamla_agent_st");
  assertStringIncludes(sent[0][1], "<szamlaszam>T-1</szamlaszam>");
});

Deno.test("finds an invoice, and knows when there is none", async () => {
  const found = create(() =>
    new Response("<szamla><alap><szamlaszam>T-1</szamlaszam></alap></szamla>")
  );
  assertEquals(await found.client.find("in_1"), "T-1");
  assertEquals(found.sent[0][0], "action-szamla_agent_xml");
  const none = create(() =>
    new Response("", { headers: { szlahu_error_code: "7" } })
  );
  assertEquals(await none.client.find("in_1"), null);
  // Any other refusal is not a "there is none".
  const refused = create(() =>
    new Response("", { headers: { szlahu_error_code: "3" } })
  );
  await assertRejects(() => refused.client.find("in_1"), SzamlazzError);
});

Deno.test("an answer without a number is a failure", async () => {
  await assertRejects(
    () => create(() => new Response("<html/>")).client.create(order),
    Error,
    "without a number",
  );
  await assertRejects(
    () => create(() => new Response("", { status: 502 })).client.find("in_1"),
    Error,
    "502",
  );
});
