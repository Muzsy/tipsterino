import { notificationOf, type Push } from "./notification.ts";
import { type SendResult, type Subscription, toBase64Url } from "./web_push.ts";

export interface PushStore {
  /** Takes the waiting ones out of the queue. */
  claim(): Promise<Push[]>;
  deleteDead(endpoints: string[]): Promise<void>;
}

export interface PushSender {
  push(
    subscription: Subscription,
    text: string,
    options: { topic: string; ttlSeconds: number },
  ): Promise<SendResult>;
}

/** So long the server of the browser waits for a phone that is switched off. */
const TTL_SECONDS = 24 * 3600;
const AT_ONCE = 20;

/** At most 32 letters, and it must not tell anything to the server. */
async function topicOf(tag: string): Promise<string> {
  const hash = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(tag),
  );
  return toBase64Url(new Uint8Array(hash)).slice(0, 32);
}

/** Sends all that waits. One that fails is not tried again. */
export async function sendPushes(store: PushStore, sender: PushSender) {
  const result = { sent: 0, gone: 0, failed: 0 };
  const dead: string[] = [];
  const deliver = async (push: Push, target: Push["subscriptions"][number]) => {
    let answer: SendResult;
    try {
      const notification = notificationOf(push, target.locale);
      answer = await sender.push(target, JSON.stringify(notification), {
        topic: await topicOf(notification.tag),
        ttlSeconds: TTL_SECONDS,
      });
    } catch (error) {
      console.error(
        `Sending to ${new URL(target.endpoint).host} failed:`,
        error instanceof Error ? error.message : error,
      );
      answer = "failed";
    }
    result[answer]++;
    if (answer === "gone") dead.push(target.endpoint);
  };

  for (;;) {
    const pushes = await store.claim();
    if (pushes.length === 0) break;
    const jobs = pushes.flatMap((push) =>
      push.subscriptions.map((target) => () => deliver(push, target))
    );
    await Promise.all(
      Array.from({ length: AT_ONCE }, async () => {
        for (let job = jobs.shift(); job; job = jobs.shift()) await job();
      }),
    );
  }
  if (dead.length > 0) await store.deleteDead(dead);
  return result;
}
