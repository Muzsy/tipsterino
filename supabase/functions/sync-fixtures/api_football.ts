// API-Football v3 access and mapping. Only the fields the app uses are typed.

import type {
  ApiAbsence,
  ApiFixtureDetails,
  ApiPrediction,
  ApiScorer,
  ApiStandings,
  MatchDataSource,
} from "./match_data.ts";

export interface ApiFixture {
  fixture: { id: number; date: string; status: { short: string } };
  league: { id: number; season: number };
  teams: {
    home: { id?: number; name: string };
    away: { id?: number; name: string };
  };
  score: { fulltime: { home: number | null; away: number | null } };
}

export interface ApiOdds {
  fixture: { id: number };
  update: string;
  bookmakers: {
    id: number;
    bets: { id: number; values: { value: string; odd: string }[] }[];
  }[];
}

export interface OddsPage {
  items: ApiOdds[];
  totalPages: number;
}

/** Where matches come from: the real API or the generated sample data. */
export interface FixtureSource {
  fixturesOn(date: string): Promise<ApiFixture[]>;
  fixturesById(ids: number[]): Promise<ApiFixture[]>;
  odds(leagueId: number, season: number, page: number): Promise<OddsPage>;
}

/** William Hill. One bookmaker, so that every user sees the same odds. */
export const BOOKMAKER_ID = 7;
/** API-Football's id for the "Match Winner" (1X2, regular time) market. */
export const MATCH_WINNER_BET_ID = 1;
/** The API accepts at most this many ids in one call. */
export const MAX_IDS_PER_CALL = 20;
/** Over on the pitch: in regular time, in extra time, on penalties. */
const FINISHED_STATUSES = ["FT", "AET", "PEN"];

const BASE_URL = "https://v3.football.api-sports.io";
const CREST_URL = "https://media.api-sports.io/football/teams";
const TIMEOUT_MS = 10_000;
const RETRY_DELAY_MS = 500;
/**
 * The Pro plan allows 300 requests a minute, which the provider enforces as 5 a
 * second. The test site and the live one share a key, so each run takes 2.
 */
const REQUEST_INTERVAL_MS = 500;
/** Waits before a request refused for its pace is repeated. */
const RATE_LIMIT_DELAYS_MS = [3_000, 10_000];

export interface RequestTiming {
  intervalMs?: number;
  retryDelayMs?: number;
  rateLimitDelaysMs?: number[];
}

interface ApiBody {
  errors?: unknown;
  paging?: { total?: number };
  response?: unknown;
}

function sleep(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

export class ApiFootballSource implements FixtureSource, MatchDataSource {
  private readonly intervalMs: number;
  private readonly retryDelayMs: number;
  /** Emptied once waiting did not help, so that a run cannot drag on. */
  private rateLimitDelaysMs: number[];
  private nextRequestAt = 0;

  constructor(
    private readonly apiKey: string,
    private readonly fetchFn: typeof fetch = fetch,
    timing: RequestTiming = {},
  ) {
    this.intervalMs = timing.intervalMs ?? REQUEST_INTERVAL_MS;
    this.retryDelayMs = timing.retryDelayMs ?? RETRY_DELAY_MS;
    this.rateLimitDelaysMs = timing.rateLimitDelaysMs ?? RATE_LIMIT_DELAYS_MS;
  }

  async fixturesOn(date: string): Promise<ApiFixture[]> {
    const body = await this.get("/fixtures", { date, timezone: "UTC" });
    return body.response as ApiFixture[];
  }

  async fixturesById(ids: number[]): Promise<ApiFixture[]> {
    const body = await this.get("/fixtures", {
      ids: ids.join("-"),
      timezone: "UTC",
    });
    return body.response as ApiFixture[];
  }

  async odds(
    leagueId: number,
    season: number,
    page: number,
  ): Promise<OddsPage> {
    const body = await this.get("/odds", {
      league: String(leagueId),
      season: String(season),
      bookmaker: String(BOOKMAKER_ID),
      bet: String(MATCH_WINNER_BET_ID),
      page: String(page),
    });
    return {
      items: body.response as ApiOdds[],
      totalPages: body.paging?.total ?? 1,
    };
  }

  /** One match with its events, lineups and statistics, 20 at a time. */
  async detailedFixtures(ids: number[]): Promise<ApiFixtureDetails[]> {
    return await this.fixturesById(ids) as ApiFixtureDetails[];
  }

  /** Players who miss the matches or may miss them, 20 matches at a time. */
  async absences(ids: number[]): Promise<ApiAbsence[]> {
    const body = await this.get("/injuries", { ids: ids.join("-") });
    return body.response as ApiAbsence[];
  }

  /** One match in a call: the API takes no more. */
  async predictions(fixtureId: number): Promise<ApiPrediction[]> {
    const body = await this.get("/predictions", {
      fixture: String(fixtureId),
    });
    return body.response as ApiPrediction[];
  }

  async standings(leagueId: number, season: number): Promise<ApiStandings[]> {
    const body = await this.get("/standings", {
      league: String(leagueId),
      season: String(season),
    });
    return body.response as ApiStandings[];
  }

  async scorers(leagueId: number, season: number): Promise<ApiScorer[]> {
    const body = await this.get("/players/topscorers", {
      league: String(leagueId),
      season: String(season),
    });
    return body.response as ApiScorer[];
  }

  /** Served from the provider's file server, without the key and the quota. */
  async crest(clubId: number): Promise<Uint8Array | null> {
    const response = await this.fetchFn(`${CREST_URL}/${clubId}.png`, {
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    if (response.status === 404) {
      await response.body?.cancel();
      return null;
    }
    if (!response.ok) {
      await response.body?.cancel();
      throw new Error(`Crest of club ${clubId}: HTTP ${response.status}`);
    }
    return new Uint8Array(await response.arrayBuffer());
  }

  /** The odds of one match. */
  async oddsOf(fixtureId: number): Promise<ApiOdds[]> {
    const body = await this.get("/odds", {
      fixture: String(fixtureId),
      bookmaker: String(BOOKMAKER_ID),
      bet: String(MATCH_WINNER_BET_ID),
    });
    return body.response as ApiOdds[];
  }

  private async get(
    path: string,
    params: Record<string, string>,
  ): Promise<ApiBody> {
    const url = `${BASE_URL}${path}?${new URLSearchParams(params)}`;
    for (const delayMs of this.rateLimitDelaysMs) {
      const body = await this.getOnce(path, url);
      if (body !== null) return body;
      // Up to a half more, so that two servers do not come back together.
      await sleep(delayMs * (1 + Math.random() / 2));
    }
    const body = await this.getOnce(path, url);
    if (body !== null) return body;
    this.rateLimitDelaysMs = [];
    throw new Error(`API-Football ${path}: too many requests`);
  }

  /** Null when the provider refused the request for its pace. */
  private async getOnce(path: string, url: string): Promise<ApiBody | null> {
    let response = await this.request(url).catch(() => null);
    // The provider allows one repeat after a timeout or a server error.
    if (response === null || response.status >= 499) {
      await response?.body?.cancel();
      await sleep(this.retryDelayMs);
      response = await this.request(url);
    }
    if (response.status === 429) {
      await response.body?.cancel();
      return null;
    }
    if (!response.ok) {
      await response.body?.cancel();
      throw new Error(`API-Football ${path}: HTTP ${response.status}`);
    }

    const body = await response.json() as ApiBody;
    // Key, plan, pace and quota problems arrive with HTTP 200 in "errors", which
    // is an empty list when all is well and an object otherwise.
    const errors = Object.entries(body.errors ?? {});
    if (errors.length > 0) {
      const text = errors.map(([key, value]) => `${key}: ${value}`).join("; ");
      // A used up daily quota has another text, and waiting does not help there.
      if (/too many requests/i.test(text)) return null;
      throw new Error(`API-Football ${path}: ${text}`);
    }
    if (!Array.isArray(body.response)) {
      throw new Error(`API-Football ${path}: unexpected response`);
    }
    return body;
  }

  private async request(url: string): Promise<Response> {
    const startAt = Math.max(Date.now(), this.nextRequestAt);
    this.nextRequestAt = startAt + this.intervalMs;
    if (startAt > Date.now()) await sleep(startAt - Date.now());
    return await this.fetchFn(url, {
      headers: { "x-apisports-key": this.apiKey },
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
  }
}

export interface FixtureRow {
  id: number;
  league_id: number;
  season: number;
  kickoff_at: string;
  status: string;
  home_team: string;
  away_team: string;
  home_club_id: number | null;
  away_club_id: number | null;
  /** Result of regular time; null until the match is over. */
  home_goals: number | null;
  away_goals: number | null;
  synced_at: string;
}

export interface OddsRow {
  fixture_id: number;
  bookmaker_id: number;
  home: number;
  draw: number;
  away: number;
  updated_at: string;
  synced_at: string;
}

function isGoalCount(value: unknown): value is number {
  return typeof value === "number" && Number.isInteger(value) && value >= 0;
}

function clubId(value: unknown): number | null {
  return Number.isInteger(value) ? value as number : null;
}

/** Returns null for an incomplete item, so that one bad match cannot stop the rest. */
export function toFixtureRow(item: ApiFixture, now: Date): FixtureRow | null {
  const id = item.fixture?.id;
  const kickoff = new Date(item.fixture?.date);
  const status = item.fixture?.status?.short;
  const home = item.teams?.home?.name?.trim();
  const away = item.teams?.away?.name?.trim();
  if (
    !Number.isInteger(id) || Number.isNaN(kickoff.getTime()) ||
    !/^[A-Z0-9]{1,5}$/.test(status ?? "") || !home || !away ||
    !Number.isInteger(item.league?.id) || !Number.isInteger(item.league?.season)
  ) {
    return null;
  }
  // "goals" would include extra time, "fulltime" is the score after 90 minutes.
  const { home: homeGoals, away: awayGoals } = item.score?.fulltime ?? {};
  const hasResult = FINISHED_STATUSES.includes(status) &&
    isGoalCount(homeGoals) && isGoalCount(awayGoals);
  return {
    id,
    league_id: item.league.id,
    season: item.league.season,
    kickoff_at: kickoff.toISOString(),
    status,
    home_team: home,
    away_team: away,
    home_club_id: clubId(item.teams.home.id),
    away_club_id: clubId(item.teams.away.id),
    home_goals: hasResult ? homeGoals : null,
    away_goals: hasResult ? awayGoals : null,
    synced_at: now.toISOString(),
  };
}

/** Returns null unless the chosen bookmaker has all three valid 1X2 odds. */
export function toOddsRow(item: ApiOdds, now: Date): OddsRow | null {
  const updated = new Date(item.update);
  const values = item.bookmakers
    ?.find((bookmaker) => bookmaker.id === BOOKMAKER_ID)
    ?.bets?.find((bet) => bet.id === MATCH_WINNER_BET_ID)
    ?.values;
  if (!values || Number.isNaN(updated.getTime())) return null;

  const price = (outcome: string): number => {
    const odd = values.find((value) => value.value === outcome)?.odd;
    return Math.round(Number(odd) * 100) / 100;
  };
  const home = price("Home");
  const draw = price("Draw");
  const away = price("Away");
  if (![home, draw, away].every((value) => value > 1 && value < 1_000_000)) {
    return null;
  }

  return {
    fixture_id: item.fixture.id,
    bookmaker_id: BOOKMAKER_ID,
    home,
    draw,
    away,
    updated_at: updated.toISOString(),
    synced_at: now.toISOString(),
  };
}
