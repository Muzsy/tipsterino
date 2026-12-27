// Pretends to be the server of a browser maker and the browser itself, for
// check_push.sh: prints its keys, then every notification that arrives, one JSON
// in each line. An address that ends with "gone" answers that the browser is gone.
// Usage: node push_receiver.mjs <port>
import crypto from "node:crypto";
import http from "node:http";

const browser = crypto.createECDH("prime256v1");
browser.generateKeys();
const auth = crypto.randomBytes(16);

const print = (value) => console.log(JSON.stringify(value));
const hkdf = (secret, salt, info, length) =>
  Buffer.from(crypto.hkdfSync("sha256", secret, salt, info, length));

/** RFC 8291 from the side of the browser. */
function decrypt(body) {
  const salt = body.subarray(0, 16);
  const sender = body.subarray(21, 21 + body[20]);
  const data = body.subarray(21 + body[20]);
  const info = Buffer.concat([Buffer.from("WebPush: info\0"), browser.getPublicKey(), sender]);
  const secret = hkdf(browser.computeSecret(sender), auth, info, 32);
  const key = hkdf(secret, salt, "Content-Encoding: aes128gcm\0", 16);
  const nonce = hkdf(secret, salt, "Content-Encoding: nonce\0", 12);
  const decipher = crypto.createDecipheriv("aes-128-gcm", key, nonce);
  decipher.setAuthTag(data.subarray(-16));
  const text = Buffer.concat([decipher.update(data.subarray(0, -16)), decipher.final()]);
  // Without the mark of the last record.
  return JSON.parse(text.subarray(0, text.lastIndexOf(2)).toString());
}

/** Whether the request is signed with the key it names. */
function isSigned(header) {
  const [, content, signature, publicKey] = header.match(/^vapid t=(.+)\.(.+), k=(.+)$/);
  const point = Buffer.from(publicKey, "base64url");
  const key = crypto.createPublicKey({
    format: "jwk",
    key: {
      kty: "EC",
      crv: "P-256",
      x: point.subarray(1, 33).toString("base64url"),
      y: point.subarray(33).toString("base64url"),
    },
  });
  return crypto.verify("sha256", Buffer.from(content), { key, dsaEncoding: "ieee-p1363" }, Buffer.from(signature, "base64url"));
}

http.createServer(async (request, response) => {
  const chunks = [];
  for await (const chunk of request) chunks.push(chunk);
  if (request.url.endsWith("gone")) {
    response.writeHead(410).end();
    return;
  }
  try {
    print({ signed: isSigned(request.headers.authorization), ...decrypt(Buffer.concat(chunks)) });
    response.writeHead(201).end();
  } catch (error) {
    print({ error: String(error) });
    response.writeHead(400).end();
  }
}).listen(Number(process.argv[2]), () =>
  print({ p256dh: browser.getPublicKey("base64url"), auth: auth.toString("base64url") }));
