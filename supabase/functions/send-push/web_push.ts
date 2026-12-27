// Sends one notification to one browser through the server of its maker: the
// text is encrypted for the browser (RFC 8291), and the request is signed with
// the key pair of this site (VAPID, RFC 8292).

export interface Subscription {
  endpoint: string;
  /** Public key and shared secret of the browser, base64url. */
  p256dh: string;
  auth: string;
}

export interface VapidKeys {
  publicKey: string;
  privateKey: string;
  /** Where the server of the browser can reach us: a https or mailto address. */
  subject: string;
}

/** "gone": the browser will never take a notification again. */
export type SendResult = "sent" | "gone" | "failed";

type Bytes = Uint8Array<ArrayBuffer>;

const P256 = { name: "ECDH", namedCurve: "P-256" };
const RECORD_SIZE = 4096;

export function toBase64Url(bytes: Uint8Array): string {
  return btoa(String.fromCharCode(...bytes))
    .replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
}

export function fromBase64Url(text: string): Bytes {
  const binary = atob(text.replaceAll("-", "+").replaceAll("_", "/"));
  return Uint8Array.from(binary, (char) => char.charCodeAt(0));
}

function concat(...parts: Uint8Array[]): Bytes {
  const all = new Uint8Array(parts.reduce((sum, it) => sum + it.length, 0));
  let offset = 0;
  for (const part of parts) {
    all.set(part, offset);
    offset += part.length;
  }
  return all;
}

const utf8 = (text: string) => concat(new TextEncoder().encode(text));

/** The private key in the form that WebCrypto reads. */
function toJwk(publicKey: string, privateKey: string): JsonWebKey {
  const point = fromBase64Url(publicKey);
  return {
    kty: "EC",
    crv: "P-256",
    x: toBase64Url(point.slice(1, 33)),
    y: toBase64Url(point.slice(33)),
    d: privateKey,
  };
}

async function hkdf(
  salt: Bytes,
  secret: Bytes,
  info: Bytes,
  length: number,
): Promise<Bytes> {
  const key = await crypto.subtle.importKey("raw", secret, "HKDF", false, [
    "deriveBits",
  ]);
  return new Uint8Array(
    await crypto.subtle.deriveBits(
      { name: "HKDF", hash: "SHA-256", salt, info },
      key,
      length * 8,
    ),
  );
}

/** `fixed` is for the example of the RFC. Otherwise both are new every time. */
export async function encrypt(
  text: string,
  { p256dh, auth }: Pick<Subscription, "p256dh" | "auth">,
  fixed?: { salt: Bytes; publicKey: string; privateKey: string },
): Promise<Bytes> {
  const salt = fixed?.salt ?? crypto.getRandomValues(new Uint8Array(16));
  let ownPublic: Bytes;
  let ownPrivate: CryptoKey;
  if (fixed) {
    ownPublic = fromBase64Url(fixed.publicKey);
    ownPrivate = await crypto.subtle.importKey(
      "jwk",
      toJwk(fixed.publicKey, fixed.privateKey),
      P256,
      false,
      ["deriveBits"],
    );
  } else {
    const pair = await crypto.subtle.generateKey(P256, true, ["deriveBits"]);
    ownPublic = new Uint8Array(
      await crypto.subtle.exportKey("raw", pair.publicKey),
    );
    ownPrivate = pair.privateKey;
  }

  const browserPublic = fromBase64Url(p256dh);
  const shared = new Uint8Array(
    await crypto.subtle.deriveBits(
      {
        name: "ECDH",
        public: await crypto.subtle.importKey(
          "raw",
          browserPublic,
          P256,
          false,
          [],
        ),
      },
      ownPrivate,
      256,
    ),
  );
  const secret = await hkdf(
    fromBase64Url(auth),
    shared,
    concat(utf8("WebPush: info\0"), browserPublic, ownPublic),
    32,
  );
  const key = await hkdf(
    salt,
    secret,
    utf8("Content-Encoding: aes128gcm\0"),
    16,
  );
  const nonce = await hkdf(
    salt,
    secret,
    utf8("Content-Encoding: nonce\0"),
    12,
  );

  const encrypted = await crypto.subtle.encrypt(
    { name: "AES-GCM", iv: nonce },
    await crypto.subtle.importKey("raw", key, "AES-GCM", false, ["encrypt"]),
    // The 2 marks the last record.
    concat(utf8(text), new Uint8Array([2])),
  );
  const recordSize = new Uint8Array(4);
  new DataView(recordSize.buffer).setUint32(0, RECORD_SIZE);
  return concat(
    salt,
    recordSize,
    new Uint8Array([ownPublic.length]),
    ownPublic,
    new Uint8Array(encrypted),
  );
}

export class WebPushSender {
  constructor(
    private readonly keys: VapidKeys,
    private readonly send: typeof fetch = fetch,
  ) {}

  /** One for each server. Apple refuses a sender that makes many. */
  private readonly tokens = new Map<
    string,
    { expiresAt: number; header: Promise<string> }
  >();

  async push(
    subscription: Subscription,
    text: string,
    options: { topic: string; ttlSeconds: number },
  ): Promise<SendResult> {
    const response = await this.send(subscription.endpoint, {
      method: "POST",
      headers: {
        "Authorization": await this.authorization(
          new URL(subscription.endpoint).origin,
        ),
        "Content-Encoding": "aes128gcm",
        "Content-Type": "application/octet-stream",
        "TTL": `${options.ttlSeconds}`,
        "Urgency": "high",
        // A later one replaces the earlier one that has not arrived yet.
        "Topic": options.topic,
      },
      body: await encrypt(text, subscription),
      // The address was given by a user, so it must not lead anywhere else.
      redirect: "manual",
      signal: AbortSignal.timeout(10_000),
    });
    const answer = await response.text();
    if (response.ok) return "sent";
    if (response.status === 404 || response.status === 410) return "gone";
    console.error(
      `${new URL(subscription.endpoint).host}: HTTP ${response.status}`,
      answer.slice(0, 200),
    );
    return "failed";
  }

  private authorization(audience: string): Promise<string> {
    const now = Date.now() / 1000;
    const known = this.tokens.get(audience);
    if (known && known.expiresAt > now + 3600) return known.header;
    // At most a day is allowed.
    const expiresAt = Math.floor(now) + 12 * 3600;
    const header = this.sign(audience, expiresAt);
    this.tokens.set(audience, { expiresAt, header });
    return header;
  }

  private async sign(audience: string, expiresAt: number): Promise<string> {
    const { publicKey, privateKey, subject } = this.keys;
    const part = (value: unknown) => toBase64Url(utf8(JSON.stringify(value)));
    const content = `${part({ typ: "JWT", alg: "ES256" })}.${
      part({ aud: audience, exp: expiresAt, sub: subject })
    }`;
    const key = await crypto.subtle.importKey(
      "jwk",
      toJwk(publicKey, privateKey),
      { name: "ECDSA", namedCurve: "P-256" },
      false,
      ["sign"],
    );
    const signature = await crypto.subtle.sign(
      { name: "ECDSA", hash: "SHA-256" },
      key,
      utf8(content),
    );
    return `vapid t=${content}.${
      toBase64Url(new Uint8Array(signature))
    }, k=${publicKey}`;
  }
}
