// Match details, league tables and club crests: the API-Football format and its
// mapping. Only codes and names are stored, never texts for the user, so the app
// can show them in any language.

import type { ApiFixture } from "./api_football.ts";

type Side = "home" | "away";

interface ApiPlayer {
  id: number | null;
  name: string | null;
  number?: number | null;
  pos?: string | null;
  grid?: string | null;
}

export interface ApiFixtureDetails extends ApiFixture {
  fixture: ApiFixture["fixture"] & {
    referee?: string | null;
    venue?: { name?: string | null; city?: string | null };
  };
  league: ApiFixture["league"] & { round?: string | null };
  score: ApiFixture["score"] & {
    halftime?: { home: number | null; away: number | null };
  };
  /** With extra time, without a penalty shoot-out. */
  goals?: { home: number | null; away: number | null };
  events?: {
    time: { elapsed: number | null; extra: number | null };
    team: { id: number };
    player: { id: number | null; name: string | null };
    assist: { id: number | null; name: string | null };
    type: string;
    detail: string;
    comments?: string | null;
  }[];
  lineups?: {
    team: { id: number };
    formation: string | null;
    coach?: { name: string | null };
    startXI?: { player: ApiPlayer }[];
    substitutes?: { player: ApiPlayer }[];
  }[];
  statistics?: {
    team: { id: number };
    statistics: { type: string; value: number | string | null }[];
  }[];
}

interface ApiRecord {
  played: number | null;
  win: number | null;
  draw: number | null;
  lose: number | null;
  goals: { for: number | null; against: number | null };
}

export interface ApiStandings {
  league: {
    standings: {
      rank: number;
      team: { id: number; name: string };
      points: number | null;
      group?: string | null;
      form?: string | null;
      description?: string | null;
      all: ApiRecord;
      home?: ApiRecord;
      away?: ApiRecord;
    }[][];
  };
}

export interface ApiScorer {
  player: { id: number; name: string };
  statistics: {
    team: { id: number; name: string };
    games?: { appearences?: number | null };
    goals: { total: number | null; assists: number | null };
    penalty?: { scored: number | null };
  }[];
}

export interface ApiAbsence {
  player: {
    id: number | null;
    name: string | null;
    /** "Missing Fixture" or "Questionable". */
    type?: string | null;
    reason?: string | null;
  };
  team: { id: number };
  fixture: { id: number };
}

export interface ApiPrediction {
  predictions?: {
    /** Such as "45%". */
    percent?: {
      home: string | null;
      draw: string | null;
      away: string | null;
    };
  };
}

export interface MatchDataSource {
  absences(ids: number[]): Promise<ApiAbsence[]>;
  detailedFixtures(ids: number[]): Promise<ApiFixtureDetails[]>;
  predictions(fixtureId: number): Promise<ApiPrediction[]>;
  standings(leagueId: number, season: number): Promise<ApiStandings[]>;
  scorers(leagueId: number, season: number): Promise<ApiScorer[]>;
  /** A PNG, or null when the club has none. */
  crest(clubId: number): Promise<Uint8Array | null>;
}

/** The chances of the outcomes in percents. */
export interface Prediction {
  home: number;
  draw: number;
  away: number;
}

export interface EventRow {
  minute: number;
  extra: number | null;
  /** The team of the event. An own goal is at the team that got the goal. */
  side: Side;
  type: string;
  player_id: number | null;
  player: string | null;
  /** Goal: who gave the pass. Substitution: the other player. */
  other_id: number | null;
  other: string | null;
}

interface LineupPlayer {
  id: number | null;
  name: string;
  number: number | null;
  position: string | null;
  /** Place on the pitch as "row:column", only for starters. */
  grid: string | null;
}

export interface LineupRow {
  formation: string | null;
  coach: string | null;
  starters: LineupPlayer[];
  substitutes: LineupPlayer[];
}

export interface AbsenceRow {
  club_id: number;
  player_id: number | null;
  player: string;
  is_doubtful: boolean;
  /** The only reason that is kept: health data of players is not stored. */
  is_suspended: boolean;
}

export interface FixtureAbsencesRow {
  fixture_id: number;
  players: AbsenceRow[];
  synced_at: string;
}

export type StatisticsRow = Record<string, number>;

export interface FixtureDetailsRow {
  fixture_id: number;
  /** Status of the match when the details were downloaded. */
  status: string;
  halftime_home: number | null;
  halftime_away: number | null;
  round: string | null;
  venue: string | null;
  city: string | null;
  referee: string | null;
  events: EventRow[];
  lineups: Record<Side, LineupRow> | null;
  statistics: Record<Side, StatisticsRow> | null;
  synced_at: string;
}

export interface StandingRow {
  group: string | null;
  rank: number;
  club_id: number;
  club: string;
  played: number;
  won: number;
  drawn: number;
  lost: number;
  goals_for: number;
  goals_against: number;
  points: number;
  /** Null when the source does not split the table. */
  home_goals: number | null;
  away_goals: number | null;
  home_won: number | null;
  away_won: number | null;
  /** Last results, the newest last, for example "WWDLW". */
  form: string | null;
  zone: "promotion" | "relegation" | null;
}

export interface ScorerRow {
  player_id: number;
  player: string;
  club_id: number;
  club: string;
  goals: number;
  assists: number;
  penalties: number;
  matches: number;
}

export interface LeagueTableRow {
  league_id: number;
  season: number;
  standings: StandingRow[];
  scorers: ScorerRow[];
  synced_at: string;
}

/** The stored name of each statistic; the rest is not used. */
const STATISTICS: Record<string, string> = {
  "Shots on Goal": "shots_on",
  "Shots off Goal": "shots_off",
  "Total Shots": "shots",
  "Blocked Shots": "shots_blocked",
  "Shots insidebox": "shots_inside_box",
  "Shots outsidebox": "shots_outside_box",
  "Fouls": "fouls",
  "Corner Kicks": "corners",
  "Offsides": "offsides",
  "Ball Possession": "possession",
  "Yellow Cards": "yellow_cards",
  "Red Cards": "red_cards",
  "Goalkeeper Saves": "saves",
  "Total passes": "passes",
  "Passes accurate": "passes_accurate",
  "expected_goals": "expected_goals",
};

function text(value: unknown): string | null {
  return typeof value === "string" && value.trim() !== "" ? value.trim() : null;
}

function count(value: unknown): number {
  return typeof value === "number" && Number.isFinite(value) ? value : 0;
}

function goals(value: unknown): number | null {
  return typeof value === "number" && Number.isInteger(value) && value >= 0
    ? value
    : null;
}

function eventType(type: string, detail: string): string | null {
  switch (type.toLowerCase()) {
    case "goal":
      return {
        "Normal Goal": "goal",
        "Own Goal": "own_goal",
        "Penalty": "penalty",
        "Missed Penalty": "missed_penalty",
      }[detail] ?? null;
    case "card":
      if (detail === "Yellow Card") return "yellow";
      return /red|second yellow/i.test(detail) ? "red" : null;
    case "subst":
      return "substitution";
    case "var":
      return "var";
    default:
      return null;
  }
}

function toPlayer({ player }: { player: ApiPlayer }): LineupPlayer | null {
  const name = text(player?.name);
  if (!name) return null;
  return {
    id: player.id ?? null,
    name,
    number: player.number ?? null,
    position: text(player.pos),
    grid: text(player.grid),
  };
}

function statistic(value: unknown): number | null {
  if (value === null || value === undefined || value === "") return null;
  // Possession comes as "43%", expected goals as "1.01".
  const number = Number(String(value).replace("%", ""));
  return Number.isFinite(number) ? number : null;
}

/** Null unless both teams have the block, because one side alone misleads. */
function bySide<T, R>(
  blocks: T[] | undefined,
  sideOf: (block: T) => Side | null,
  convert: (block: T) => R | null,
): Record<Side, R> | null {
  const sides: Partial<Record<Side, R>> = {};
  for (const block of blocks ?? []) {
    const side = sideOf(block);
    const row = side && convert(block);
    if (side && row) sides[side] = row;
  }
  return sides.home && sides.away
    ? { home: sides.home, away: sides.away }
    : null;
}

const GOALS = ["goal", "penalty", "own_goal"];

/**
 * The source does not say which team it lists an own goal at, so the side is the
 * one that adds up to the final score.
 */
function placeOwnGoals(
  events: EventRow[],
  score: ApiFixtureDetails["goals"],
): EventRow[] {
  const turned = events.map((event): EventRow =>
    event.type === "own_goal"
      ? { ...event, side: event.side === "home" ? "away" : "home" }
      : event
  );
  const addsUp = (list: EventRow[]) =>
    (["home", "away"] as const).every((side) =>
      list.filter((event) => event.side === side && GOALS.includes(event.type))
        .length === score?.[side]
    );
  return !addsUp(events) && addsUp(turned) ? turned : events;
}

export function toDetailsRow(
  item: ApiFixtureDetails,
  now: Date,
): FixtureDetailsRow {
  const sideOf = (block: { team: { id: number } }): Side | null => {
    const id = block.team?.id;
    if (id === undefined || id === null) return null;
    if (id === item.teams.home.id) return "home";
    return id === item.teams.away.id ? "away" : null;
  };

  const events = (item.events ?? []).flatMap((event): EventRow[] => {
    const side = sideOf(event);
    const type = eventType(event.type ?? "", event.detail ?? "");
    const minute = event.time?.elapsed;
    // Kicks of a penalty shoot-out are not goals of the match.
    if (!side || !type || typeof minute !== "number") return [];
    if (/penalty shootout/i.test(event.comments ?? "")) return [];
    return [{
      minute,
      extra: event.time.extra ?? null,
      side,
      type,
      player_id: event.player?.id ?? null,
      player: text(event.player?.name),
      other_id: event.assist?.id ?? null,
      other: text(event.assist?.name),
    }];
  });

  const halftime = item.score?.halftime;
  const halftimeHome = goals(halftime?.home);
  const halftimeAway = goals(halftime?.away);
  const hasHalftime = halftimeHome !== null && halftimeAway !== null;

  return {
    fixture_id: item.fixture.id,
    status: item.fixture.status.short,
    halftime_home: hasHalftime ? halftimeHome : null,
    halftime_away: hasHalftime ? halftimeAway : null,
    round: text(item.league.round),
    venue: text(item.fixture.venue?.name),
    city: text(item.fixture.venue?.city),
    referee: text(item.fixture.referee),
    events: placeOwnGoals(events, item.goals),
    lineups: bySide(item.lineups, sideOf, (lineup) => {
      const players = (list?: { player: ApiPlayer }[]) =>
        (list ?? []).map(toPlayer).filter((player) => player !== null);
      const starters = players(lineup.startXI);
      return starters.length === 0 ? null : {
        formation: text(lineup.formation),
        coach: text(lineup.coach?.name),
        starters,
        substitutes: players(lineup.substitutes),
      };
    }),
    statistics: bySide(item.statistics, sideOf, (block) => {
      const row: StatisticsRow = {};
      for (const { type, value } of block.statistics ?? []) {
        const name = STATISTICS[type];
        const number = statistic(value);
        if (name && number !== null) row[name] = number;
      }
      return Object.keys(row).length > 0 ? row : null;
    }),
    synced_at: now.toISOString(),
  };
}

/** One row for each asked match, so that a recovered player disappears. */
export function toAbsenceRows(
  ids: number[],
  response: ApiAbsence[],
  now: Date,
): FixtureAbsencesRow[] {
  return ids.map((id) => {
    const players = new Map<string, AbsenceRow>();
    for (const { player, team, fixture } of response) {
      const name = text(player?.name);
      const isDoubtful = player?.type === "Questionable";
      if (fixture?.id !== id || !name || !Number.isInteger(team?.id)) continue;
      if (!isDoubtful && player.type !== "Missing Fixture") continue;
      // The source can list a player twice.
      players.set(`${team.id} ${player.id ?? name}`, {
        club_id: team.id,
        player_id: player.id ?? null,
        player: name,
        is_doubtful: isDoubtful,
        is_suspended: /suspended|\bcards?\b/i.test(player.reason ?? ""),
      });
    }
    return {
      fixture_id: id,
      players: [...players.values()],
      synced_at: now.toISOString(),
    };
  });
}

/** Null without a usable prediction. */
export function toPrediction(response: ApiPrediction[]): Prediction | null {
  const percent = response[0]?.predictions?.percent;
  const [home, draw, away] = [percent?.home, percent?.draw, percent?.away].map(
    (text) => /^\d{1,3}%$/.test(text ?? "") ? parseInt(text!) : NaN,
  );
  const isUsable = [home, draw, away].every((value) => value <= 100) &&
    home + draw + away > 0;
  return isUsable ? { home, draw, away } : null;
}

function zone(description: string | null): StandingRow["zone"] {
  if (!description) return null;
  if (/relegation/i.test(description)) return "relegation";
  return /promotion|league|qualification|finals|play.?offs/i.test(description)
    ? "promotion"
    : null;
}

export function toStandingRows(response: ApiStandings[]): StandingRow[] {
  return (response[0]?.league?.standings ?? []).flat().flatMap((item) => {
    const club = text(item.team?.name);
    if (!club || !Number.isInteger(item.rank)) return [];
    return [{
      group: text(item.group),
      rank: item.rank,
      club_id: item.team.id,
      club,
      played: count(item.all?.played),
      won: count(item.all?.win),
      drawn: count(item.all?.draw),
      lost: count(item.all?.lose),
      goals_for: count(item.all?.goals?.for),
      goals_against: count(item.all?.goals?.against),
      points: count(item.points),
      home_goals: item.home?.goals?.for ?? null,
      away_goals: item.away?.goals?.for ?? null,
      home_won: item.home?.win ?? null,
      away_won: item.away?.win ?? null,
      form: text(item.form),
      zone: zone(text(item.description)),
    }];
  });
}

export function toScorerRows(response: ApiScorer[]): ScorerRow[] {
  return response.flatMap((item) => {
    const player = text(item.player?.name);
    const season = item.statistics?.[0];
    const club = text(season?.team?.name);
    const goals = count(season?.goals?.total);
    if (!player || !club || goals === 0) return [];
    return [{
      player_id: item.player.id,
      player,
      club_id: season.team.id,
      club,
      goals,
      assists: count(season.goals.assists),
      penalties: count(season.penalty?.scored),
      matches: count(season.games?.appearences),
    }];
  });
}

const PNG_START = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
const MAX_CREST_BYTES = 200_000;

export function isUsableCrest(image: Uint8Array): boolean {
  return image.length <= MAX_CREST_BYTES &&
    PNG_START.every((byte, i) => image[i] === byte);
}
