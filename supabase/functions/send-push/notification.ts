// What a notification says. The same sentences as in the app (app/lib/l10n), but
// the server has to write them, because the app is closed. A message is never
// quoted: anybody may see the locked screen of a phone.

import type { Subscription } from "./web_push.ts";

export type Kind =
  | "message"
  | "friend_request"
  | "challenge"
  | "team_invitation"
  | "team_message"
  | "ticket"
  | "reminder"
  | "new_player"
  | "penalty"
  | "more_less"
  | "card_battle"
  | "football_quiz";

/** One row of public.claim_pushes(). */
export interface Push {
  kind: Kind;
  /** The sender of a message or the challenge, for the address. */
  id: string | null;
  code: string | null;
  xp: number | null;
  nickname: string | null;
  team_name: string | null;
  subscriptions: (Subscription & { locale: string })[];
}

/** What app/web/push-worker.js shows. */
export interface Notification {
  title: string;
  body: string;
  /** Where a tap leads inside the app. */
  path: string;
  /** A newer one with the same tag replaces the older one. */
  tag: string;
}

interface Texts {
  titles: Record<Kind, string>;
  message: (push: Push) => string;
  friend_request: (push: Push) => string;
  team_invitation: (push: Push) => string;
  team_message: (push: Push) => string;
  challenge: Record<string, (push: Push) => string>;
  penalty: Record<string, (push: Push) => string>;
  more_less: Record<string, (push: Push) => string>;
  football_quiz: Record<string, (push: Push) => string>;
  card_battle: Record<string, (push: Push) => string>;
  ticket: (push: Push) => string;
  reminder: (push: Push) => string;
  new_player: (push: Push) => string;
}

const hu: Texts = {
  titles: {
    message: "Új üzenet",
    friend_request: "Barátkérés",
    challenge: "Kihívás",
    team_invitation: "Csapatmeghívás",
    team_message: "Csapatchat",
    ticket: "Szelvény",
    reminder: "Még tippelhetsz",
    new_player: "Új játékos",
    penalty: "Tizenegyespárbaj",
    more_less: "Több vagy kevesebb?",
    football_quiz: "Focikvíz",
    card_battle: "Focikártya-csata",
  },
  message: ({ nickname }) => `${nickname} üzenetet küldött.`,
  friend_request: ({ nickname }) => `${nickname} barátnak jelölt.`,
  team_invitation: ({ nickname, team_name }) =>
    `${nickname} meghívott a csapatába: ${team_name}`,
  team_message: ({ nickname, team_name }) =>
    `${nickname} írt a csapatnak: ${team_name}`,
  ticket: () => "Lezárult egy szelvényed. Nézd meg az eredményt!",
  reminder: ({ code }) =>
    code === "team_match"
      ? "Hamarosan lezárul a csapatmeccs, és még nem tippeltél."
      : code === "cup"
      ? "Hamarosan lezárul a kupa fordulója, és még nem tippeltél."
      : code === "machine"
      ? "Hamarosan lezárul a gép elleni forduló, és még nem tippeltél."
      : "Ma még nem válaszoltál a napi kérdésre.",
  new_player: ({ nickname }) => `${nickname} regisztrált.`,
  challenge: {
    invited: () => "Egy barátod kihívott.",
    accepted: () => "Elfogadták a kihívásodat.",
    declined: () => "Elutasították a kihívásodat.",
    expired: () => "A kihívásodra nem jött időben válasz.",
    won: ({ xp }) => `Nyertél! +${xp ?? 0} XP`,
    lost: () => "Az ellenfeled nyert.",
    draw: () => "Döntetlen lett.",
    other: () => "Változás történt a kihívásodban.",
  },
  penalty: {
    invited: ({ nickname }) => `${nickname} párbajra hívott. Átvered?`,
    invited_live: ({ nickname }) => `${nickname} most rád vár egy párbajra!`,
    won: ({ nickname }) => `Nyertél ${nickname} ellen!`,
    lost: ({ nickname }) => `Vesztettél ${nickname} ellen`,
    draw: ({ nickname }) => `Döntetlen ${nickname} ellen`,
    expired: ({ nickname }) => `${nickname} nem válaszolt időben.`,
    other: () => "Változás történt a párbajodban.",
  },
  card_battle: {
    invited: ({ nickname }) => `${nickname} kihívott. Válaszolj a lapjára!`,
    invited_live: ({ nickname }) => `${nickname} most rád vár a kezdéssel!`,
    your_turn: ({ nickname }) => `${nickname} lépett, te jössz!`,
    won: ({ nickname }) => `Nyertél ${nickname} ellen!`,
    lost: ({ nickname }) => `Vesztettél ${nickname} ellen`,
    declined: ({ nickname }) => `${nickname} most nem játszik.`,
    expired: ({ nickname }) => `${nickname} nem válaszolt időben.`,
    other: () => "Változás történt a játékodban.",
  },
  football_quiz: {
    invited: ({ nickname }) =>
      nickname ? `${nickname} Focikvízre hívott!` : "Focikvízre hívtak!",
    won: () => "Megnyerted a Focikvízt!",
    lost: () => "Megvan a Focikvíz eredménye.",
    draw: () => "Holtverseny lett a Focikvízben.",
    expired: () => "Lejárt a Focikvíz-kihívás.",
    other: () => "Hír érkezett a Focikvízről.",
  },
  // Without a name when more than two played.
  more_less: {
    invited: ({ nickname }) =>
      `${nickname} játszani hív. Ki tud többet a fociról?`,
    invited_live: ({ nickname }) => `${nickname} most rád vár a kezdéssel!`,
    won: ({ nickname }) =>
      nickname ? `Nyertél ${nickname} ellen!` : "Nyertél a barátaid ellen!",
    lost: ({ nickname }) =>
      nickname
        ? `Vesztettél ${nickname} ellen`
        : "Megvan a végeredmény, ezúttal más nyert.",
    draw: ({ nickname }) => `Döntetlen ${nickname} ellen`,
    expired: () => "Senki nem játszott veled időben.",
    other: () => "Változás történt a játékodban.",
  },
};

const en: Texts = {
  titles: {
    message: "New message",
    friend_request: "Friend request",
    challenge: "Challenge",
    team_invitation: "Team invitation",
    team_message: "Team chat",
    ticket: "Ticket",
    reminder: "You can still tip",
    new_player: "New player",
    penalty: "Penalty duel",
    more_less: "More or less?",
    football_quiz: "Football Quiz",
    card_battle: "Football cards",
  },
  message: ({ nickname }) => `${nickname} sent you a message.`,
  friend_request: ({ nickname }) => `${nickname} sent you a friend request.`,
  team_invitation: ({ nickname, team_name }) =>
    `${nickname} invited you to their team: ${team_name}`,
  team_message: ({ nickname, team_name }) =>
    `${nickname} wrote to the team: ${team_name}`,
  ticket: () => "One of your tickets is settled. See the result!",
  reminder: ({ code }) =>
    code === "team_match"
      ? "The team match closes soon and you have not tipped yet."
      : code === "cup"
      ? "The round of your cup closes soon and you have not tipped yet."
      : code === "machine"
      ? "The round against the machine closes soon and you have not tipped yet."
      : "You have not answered the question of the day yet.",
  new_player: ({ nickname }) => `${nickname} signed up.`,
  challenge: {
    invited: () => "A friend challenged you.",
    accepted: () => "Your challenge was accepted.",
    declined: () => "Your challenge was declined.",
    expired: () => "Your challenge was not answered in time.",
    won: ({ xp }) => `You won! +${xp ?? 0} XP`,
    lost: () => "Your opponent won.",
    draw: () => "It ended in a draw.",
    other: () => "There is news about your challenge.",
  },
  penalty: {
    invited: ({ nickname }) =>
      `${nickname} invited you to a duel. Can you fool them?`,
    invited_live: ({ nickname }) =>
      `${nickname} is waiting for you to start a duel!`,
    won: ({ nickname }) => `You won against ${nickname}!`,
    lost: ({ nickname }) => `You lost against ${nickname}`,
    draw: ({ nickname }) => `A draw against ${nickname}`,
    expired: ({ nickname }) => `${nickname} did not answer in time.`,
    other: () => "There is news about your duel.",
  },
  card_battle: {
    invited: ({ nickname }) => `${nickname} challenged you. Answer the card!`,
    invited_live: ({ nickname }) => `${nickname} is waiting for you to start!`,
    your_turn: ({ nickname }) => `${nickname} has moved, it is your turn!`,
    won: ({ nickname }) => `You won against ${nickname}!`,
    lost: ({ nickname }) => `You lost to ${nickname}`,
    declined: ({ nickname }) => `${nickname} is not playing now.`,
    expired: ({ nickname }) => `${nickname} did not answer in time.`,
    other: () => "There is news about your game.",
  },
  football_quiz: {
    invited: ({ nickname }) =>
      nickname
        ? `${nickname} invited you to a Football Quiz!`
        : "You’ve been invited to a Football Quiz!",
    won: () => "You won the Football Quiz!",
    lost: () => "Your Football Quiz result is in.",
    draw: () => "The Football Quiz ended in a tie.",
    expired: () => "Your Football Quiz challenge has expired.",
    other: () => "There is news about your Football Quiz.",
  },
  more_less: {
    invited: ({ nickname }) =>
      `${nickname} invited you to play. Who knows more about football?`,
    invited_live: ({ nickname }) => `${nickname} is waiting for you to start!`,
    won: ({ nickname }) =>
      nickname
        ? `You won against ${nickname}!`
        : "You won against your friends!",
    lost: ({ nickname }) =>
      nickname
        ? `You lost against ${nickname}`
        : "The result is in, somebody else won this time.",
    draw: ({ nickname }) => `A draw against ${nickname}`,
    expired: () => "Nobody played with you in time.",
    other: () => "There is news about your game.",
  },
};

/** The languages of the app. Any other one gets English. */
const TEXTS: Record<string, Texts> = { hu, en };

function pathOf(push: Push): string {
  switch (push.kind) {
    case "message":
      return `/chat/${push.id}`;
    case "friend_request":
      return "/friends";
    case "challenge":
      return push.id ? `/challenges/${push.id}` : "/challenges";
    case "team_invitation":
      return "/team";
    case "team_message":
      return "/team/chat";
    case "ticket":
      return "/bets";
    case "reminder":
      return push.code === "team_match"
        ? "/team"
        : push.code === "cup"
        ? "/cups"
        : push.code === "machine"
        ? "/machine"
        : "/home";
    case "penalty":
      return push.id ? `/penalty/${push.id}` : "/play";
    case "more_less":
      return push.id ? `/more-less/${push.id}` : "/play";
    case "football_quiz":
      return push.id ? `/football-quiz/${push.id}` : "/play";
    case "card_battle":
      return push.id ? `/card-battle/${push.id}` : "/play";
    case "new_player":
      return "/events";
  }
}

export function notificationOf(push: Push, locale: string): Notification {
  const texts = TEXTS[locale] ?? en;
  const path = pathOf(push);
  return {
    title: texts.titles[push.kind],
    body: push.kind === "challenge" || push.kind === "penalty" ||
        push.kind === "more_less" || push.kind === "card_battle" ||
        push.kind === "football_quiz"
      ? (texts[push.kind][push.code ?? ""] ?? texts[push.kind].other)(push)
      : texts[push.kind](push),
    path,
    tag: path,
  };
}
