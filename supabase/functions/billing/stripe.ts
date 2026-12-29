// The few calls of the Stripe API that billing needs, without its SDK.

/** The shape of the answers read here belongs to this version. */
const API_VERSION = "2026-04-22.dahlia";
const API = "https://api.stripe.com/v1";
/** An older webhook call can be a repeated one of somebody else. */
const TOLERANCE_SECONDS = 300;

export type Params = {
  [key: string]: string | number | boolean | Params | (string | Params)[];
};

export class StripeError extends Error {
  constructor(message: string, readonly code: string | null) {
    super(message);
  }
}

/** `{a: {b: [1]}}` becomes `a[b][0]=1`. */
export function encodeForm(params: Params): URLSearchParams {
  const form = new URLSearchParams();
  const add = (name: string, value: unknown) => {
    if (value !== null && typeof value === "object") {
      for (const [key, inner] of Object.entries(value)) {
        add(`${name}[${key}]`, inner);
      }
    } else {
      form.append(name, String(value));
    }
  };
  for (const [key, value] of Object.entries(params)) add(key, value);
  return form;
}

// deno-lint-ignore no-explicit-any
export type StripeObject = any;

export interface Stripe {
  get(path: string, params?: Params): Promise<StripeObject>;
  /** With `key`, a repeated call does not do it again. */
  post(path: string, params: Params, key?: string): Promise<StripeObject>;
  delete(path: string): Promise<StripeObject>;
}

export class StripeClient implements Stripe {
  constructor(private readonly secretKey: string) {}

  get(path: string, params: Params = {}) {
    const query = encodeForm(params).toString();
    return this.#call("GET", query ? `${path}?${query}` : path);
  }

  post(path: string, params: Params, key?: string) {
    return this.#call("POST", path, encodeForm(params), key);
  }

  delete(path: string) {
    return this.#call("DELETE", path);
  }

  async #call(
    method: string,
    path: string,
    body?: URLSearchParams,
    key?: string,
  ): Promise<StripeObject> {
    const response = await fetch(`${API}${path}`, {
      method,
      body,
      headers: {
        "Authorization": `Bearer ${this.secretKey}`,
        "Stripe-Version": API_VERSION,
        ...(key ? { "Idempotency-Key": key } : {}),
      },
      signal: AbortSignal.timeout(20_000),
    });
    const answer = await response.json();
    if (!response.ok) {
      const { message, code } = answer.error ?? {};
      throw new StripeError(
        `Stripe ${response.status} on ${method} ${
          path.split("?")[0]
        }: ${message}`,
        code ?? null,
      );
    }
    return answer;
  }
}

/** Whether `payload` was signed by Stripe with the secret of the webhook. */
export async function isSignedByStripe(
  payload: string,
  header: string,
  secret: string,
  now = Date.now(),
): Promise<boolean> {
  const parts = header.split(",").map((part) => part.trim().split("=", 2));
  const time = parts.find(([name]) => name === "t")?.[1] ?? "";
  if (!(Math.abs(now / 1000 - Number(time || NaN)) <= TOLERANCE_SECONDS)) {
    return false;
  }
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["verify"],
  );
  const signed = new TextEncoder().encode(`${time}.${payload}`);
  for (const [name, value] of parts) {
    if (name !== "v1" || !/^([0-9a-f]{2})+$/.test(value ?? "")) continue;
    const signature = Uint8Array.from(
      value.match(/../g)!,
      (byte) => parseInt(byte, 16),
    );
    if (await crypto.subtle.verify("HMAC", key, signature, signed)) return true;
  }
  return false;
}
