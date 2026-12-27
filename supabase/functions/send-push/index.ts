// Sends what waits in public.push_queue to the browsers of the users. Started by
// the database, see docs/core_logic/push.md.

// Named in full: a self-hosted server does not read this function's deno.json.
// deno-lint-ignore no-import-prefix
import { createClient } from "npm:@supabase/supabase-js@2.121.0";

import { type PushStore, sendPushes } from "./send.ts";
import { WebPushSender } from "./web_push.ts";

/** What the user reads on an open page meanwhile is not sent. */
const DELAY_MS = 5_000;

function env(name: string): string {
  return Deno.env.get(name)?.trim() ?? "";
}

function createStore(): PushStore {
  const client = createClient(
    env("SUPABASE_URL"),
    env("SUPABASE_SERVICE_ROLE_KEY"),
    { auth: { persistSession: false } },
  );
  const check = <T>(result: { data: T; error: { message: string } | null }) => {
    if (result.error) throw new Error(`Database: ${result.error.message}`);
    return result.data;
  };
  return {
    async claim() {
      return check(await client.rpc("claim_pushes")) ?? [];
    },
    async deleteDead(endpoints) {
      check(
        await client.rpc("delete_dead_push_subscriptions", {
          p_endpoints: endpoints,
        }),
      );
    },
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

// Outside the handler, so that the next requests use the same signatures.
const sender = new WebPushSender({
  publicKey: env("PUSH_PUBLIC_KEY"),
  privateKey: env("PUSH_PRIVATE_KEY"),
  subject: env("PUSH_SUBJECT"),
});

Deno.serve(async (request) => {
  if (request.method !== "POST") {
    return Response.json({ error: "method_not_allowed" }, { status: 405 });
  }
  const secret = env("SEND_PUSH_SECRET");
  for (
    const name of [
      "SEND_PUSH_SECRET",
      "PUSH_PUBLIC_KEY",
      "PUSH_PRIVATE_KEY",
      "PUSH_SUBJECT",
    ]
  ) {
    if (!env(name)) {
      console.error(`${name} is not set`);
      return Response.json({ error: "not_configured" }, { status: 500 });
    }
  }
  if (!await sameSecret(request.headers.get("x-push-secret") ?? "", secret)) {
    return Response.json({ error: "unauthorized" }, { status: 401 });
  }

  try {
    await new Promise((resolve) => setTimeout(resolve, DELAY_MS));
    const result = await sendPushes(createStore(), sender);
    console.log("send-push finished", result);
    return Response.json(result);
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    console.error("send-push failed:", message);
    return Response.json({ error: message }, { status: 500 });
  }
});
