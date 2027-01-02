import { assertEquals } from "@std/assert";

import { notificationOf, type Push } from "./notification.ts";
import { sendPushes } from "./send.ts";

function push(values: Partial<Push>): Push {
  return {
    kind: "message",
    id: "u1",
    code: null,
    xp: null,
    nickname: "Zsófi",
    team_name: null,
    subscriptions: [],
    ...values,
  };
}

function browser(name: string, locale = "hu") {
  return {
    endpoint: `https://push.example.com/${name}`,
    p256dh: "",
    auth: "",
    locale,
  };
}

Deno.test("tells what happened in the language of the browser", () => {
  assertEquals(notificationOf(push({}), "hu"), {
    title: "Új üzenet",
    body: "Zsófi üzenetet küldött.",
    path: "/chat/u1",
    tag: "/chat/u1",
  });
  assertEquals(
    notificationOf(push({}), "de").body,
    "Zsófi sent you a message.",
  );
  const won = push({ kind: "challenge", id: "c1", code: "won", xp: 30 });
  assertEquals(notificationOf(won, "hu").body, "Nyertél! +30 XP");
  assertEquals(notificationOf(won, "hu").path, "/challenges/c1");
  const unknown = push({ kind: "challenge", id: "c1", code: "new_code" });
  assertEquals(
    notificationOf(unknown, "en").body,
    "There is news about your challenge.",
  );
  const duel = push({ kind: "penalty", id: "p1", code: "invited_live" });
  assertEquals(notificationOf(duel, "hu"), {
    title: "Tizenegyespárbaj",
    body: "Zsófi most rád vár egy párbajra!",
    path: "/penalty/p1",
    tag: "/penalty/p1",
  });
  assertEquals(
    notificationOf({ ...duel, code: "new_code" }, "en").body,
    "There is news about your duel.",
  );
  const quiz = push({ kind: "more_less", id: "m1", code: "won" });
  assertEquals(notificationOf(quiz, "hu").path, "/more-less/m1");
  assertEquals(notificationOf(quiz, "hu").body, "Nyertél Zsófi ellen!");
  assertEquals(
    notificationOf({ ...quiz, nickname: null }, "hu").body,
    "Nyertél a barátaid ellen!",
  );
  const footballQuiz = push({
    kind: "football_quiz",
    id: "q1",
    code: "invited",
  });
  assertEquals(notificationOf(footballQuiz, "hu").path, "/football-quiz/q1");
  assertEquals(
    notificationOf(footballQuiz, "en").body,
    "Zsófi invited you to a Football Quiz!",
  );
  const cards = push({ kind: "card_battle", id: "c1", code: "your_turn" });
  assertEquals(notificationOf(cards, "hu").path, "/card-battle/c1");
  assertEquals(notificationOf(cards, "hu").body, "Zsófi lépett, te jössz!");
  const team = push({ kind: "team_message", team_name: "Sasok" });
  assertEquals(notificationOf(team, "hu").body, "Zsófi írt a csapatnak: Sasok");
  const ticket = push({ kind: "ticket", nickname: null });
  assertEquals(notificationOf(ticket, "hu").path, "/bets");
  const reminder = push({ kind: "reminder", code: "machine", nickname: null });
  assertEquals(notificationOf(reminder, "en").title, "You can still tip");
  assertEquals(notificationOf(reminder, "en").path, "/machine");
  const cup = push({ kind: "reminder", code: "cup", nickname: null });
  assertEquals(notificationOf(cup, "hu").path, "/cups");
  assertEquals(notificationOf(push({ kind: "new_player" }), "hu"), {
    title: "Új játékos",
    body: "Zsófi regisztrált.",
    path: "/events",
    tag: "/events",
  });
});

Deno.test("sends to every browser and forgets the dead ones", async () => {
  const batches = [
    [
      push({
        subscriptions: [browser("ok"), browser("gone"), browser("error")],
      }),
    ],
    [push({ kind: "friend_request", subscriptions: [browser("ok", "en")] })],
  ];
  const sent: string[] = [];
  let dead: string[] = [];
  const result = await sendPushes({
    claim: () => Promise.resolve(batches.shift() ?? []),
    deleteDead: (endpoints) => {
      dead = endpoints;
      return Promise.resolve();
    },
  }, {
    push: ({ endpoint }, text, { topic }) => {
      assertEquals(topic.length, 32);
      if (endpoint.endsWith("error")) throw new Error("no answer");
      if (endpoint.endsWith("gone")) return Promise.resolve("gone");
      sent.push(JSON.parse(text).body);
      return Promise.resolve("sent");
    },
  });
  assertEquals(result, { sent: 2, gone: 1, failed: 1 });
  assertEquals(sent, [
    "Zsófi üzenetet küldött.",
    "Zsófi sent you a friend request.",
  ]);
  assertEquals(dead, ["https://push.example.com/gone"]);
});
