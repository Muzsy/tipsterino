import { assertEquals } from "@std/assert";

import {
  encrypt,
  fromBase64Url,
  type Subscription,
  toBase64Url,
  WebPushSender,
} from "./web_push.ts";

// The example of RFC 8291, section 5 and appendix A.
const EXAMPLE = {
  text: "When I grow up, I want to be a watermelon",
  publicKey:
    "BP4z9KsN6nGRTbVYI_c7VJSPQTBtkgcy27mlmlMoZIIgDll6e3vCYLocInmYWAmS6TlzAC8wEqKK6PBru3jl7A8",
  privateKey: "yfWPiYE-n46HLnH0KqZOF1fJJU3MYrct3AELtAQ-oRw",
  p256dh:
    "BCVxsr7N_eNgVRqvHtD0zTZsEc6-VV-JvLexhqUzORcxaOzi6-AYWXvTBHm4bjyPjs7Vd8pZGH6SRpkNtoIAiw4",
  auth: "BTBZMqHH6r4Tts7J_aSIgg",
  salt: "DGv6ra1nlYgDCS1FRnbzlw",
  body:
    "DGv6ra1nlYgDCS1FRnbzlwAAEABBBP4z9KsN6nGRTbVYI_c7VJSPQTBtkgcy27mlmlMoZIIgDll6e3vCYLocInmYWAmS6TlzAC8wEqKK6PBru3jl7A_yl95bQpu6cVPTpK4Mqgkf1CXztLVBSt2Ks3oZwbuwXPXLWyouBWLVWGNWQexSgSxsj_Qulcy4a-fN",
};

const SUBSCRIPTION: Subscription = {
  endpoint: "https://web.push.apple.com/abc",
  p256dh: EXAMPLE.p256dh,
  auth: EXAMPLE.auth,
};

Deno.test("encrypts the example of the RFC", async () => {
  const body = await encrypt(EXAMPLE.text, EXAMPLE, {
    salt: fromBase64Url(EXAMPLE.salt),
    publicKey: EXAMPLE.publicKey,
    privateKey: EXAMPLE.privateKey,
  });
  assertEquals(toBase64Url(body), EXAMPLE.body);
});

function sender(status: number, requests: Request[] = []) {
  return new WebPushSender(
    { ...EXAMPLE, subject: "https://example.com" },
    (input, init) => {
      requests.push(new Request(input, init));
      return Promise.resolve(new Response(null, { status }));
    },
  );
}

const OPTIONS = { topic: "topic", ttlSeconds: 60 };

Deno.test("signs the request for the server of the browser", async () => {
  const requests: Request[] = [];
  const push = sender(201, requests);
  assertEquals(await push.push(SUBSCRIPTION, "hi", OPTIONS), "sent");
  await push.push(SUBSCRIPTION, "hi", OPTIONS);

  const headers = requests[0].headers;
  assertEquals(headers.get("ttl"), "60");
  assertEquals(headers.get("topic"), "topic");
  const [, token, key] = headers.get("authorization")!
    .match(/^vapid t=(.+), k=(.+)$/)!;
  assertEquals(key, EXAMPLE.publicKey);
  const [head, claims, signature] = token.split(".");
  const { aud, sub, exp } = JSON.parse(atob(claims));
  assertEquals([aud, sub], [
    "https://web.push.apple.com",
    "https://example.com",
  ]);
  assertEquals(
    exp > Date.now() / 1000 && exp < Date.now() / 1000 + 86400,
    true,
  );
  const verified = await crypto.subtle.verify(
    { name: "ECDSA", hash: "SHA-256" },
    await crypto.subtle.importKey(
      "raw",
      fromBase64Url(EXAMPLE.publicKey),
      { name: "ECDSA", namedCurve: "P-256" },
      false,
      ["verify"],
    ),
    fromBase64Url(signature),
    new TextEncoder().encode(`${head}.${claims}`),
  );
  assertEquals(verified, true);

  // The same token again, but never the same encryption.
  assertEquals(
    requests[1].headers.get("authorization"),
    headers.get("authorization"),
  );
  const [first, second] = await Promise.all(requests.map((it) => it.bytes()));
  assertEquals(toBase64Url(first) === toBase64Url(second), false);
});

Deno.test("tells a browser that is gone from a passing failure", async () => {
  assertEquals(await sender(410).push(SUBSCRIPTION, "hi", OPTIONS), "gone");
  assertEquals(await sender(404).push(SUBSCRIPTION, "hi", OPTIONS), "gone");
  assertEquals(await sender(503).push(SUBSCRIPTION, "hi", OPTIONS), "failed");
  assertEquals(await sender(302).push(SUBSCRIPTION, "hi", OPTIONS), "failed");
});
