import { assertEquals } from "@std/assert";

import { encodeForm, isSignedByStripe } from "./stripe.ts";

const SECRET = "whsec_test";

async function sign(payload: string, time: number): Promise<string> {
  const encoder = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    encoder.encode(SECRET),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = new Uint8Array(
    await crypto.subtle.sign("HMAC", key, encoder.encode(`${time}.${payload}`)),
  );
  return Array.from(signature, (b) => b.toString(16).padStart(2, "0")).join("");
}

Deno.test("writes nested parameters as Stripe reads them", () => {
  assertEquals(
    decodeURIComponent(
      encodeForm({
        mode: "subscription",
        line_items: [{ price: "price_1", quantity: 1 }],
        managed_payments: { enabled: true },
        lookup_keys: ["a", "b"],
      }).toString(),
    ),
    "mode=subscription&line_items[0][price]=price_1&line_items[0][quantity]=1" +
      "&managed_payments[enabled]=true&lookup_keys[0]=a&lookup_keys[1]=b",
  );
});

Deno.test("believes only what Stripe signed just now", async () => {
  const now = 1_800_000_000_000;
  const time = now / 1000;
  const good = await sign("{}", time);
  const check = (payload: string, header: string) =>
    isSignedByStripe(payload, header, SECRET, now);

  assertEquals(await check("{}", `t=${time},v1=${good}`), true);
  // While the secret is replaced, there are two.
  assertEquals(await check("{}", `t=${time},v1=00ff,v1=${good}`), true);
  assertEquals(await check('{"a":1}', `t=${time},v1=${good}`), false);
  assertEquals(await check("{}", `t=${time},v0=${good}`), false);
  assertEquals(await check("{}", `v1=${good}`), false);
  assertEquals(await check("{}", ""), false);
  const old = time - 301;
  assertEquals(
    await check("{}", `t=${old},v1=${await sign("{}", old)}`),
    false,
  );
});
