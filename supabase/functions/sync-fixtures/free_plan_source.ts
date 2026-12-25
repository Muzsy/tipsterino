// API-Football's free plan, for testing: it knows only yesterday, today and
// tomorrow (UTC), refuses the "ids" parameter and odds of the current season
// by league, and allows 10 requests a minute and 100 a day.

import {
  type ApiFixture,
  ApiFootballSource,
  type FixtureSource,
  type OddsPage,
} from "./api_football.ts";

const DAY_MS = 24 * 60 * 60 * 1000;
/** Keeps a run under 10 requests a minute. */
const REQUEST_INTERVAL_MS = 6_500;
/** With two days of matches this makes at most 14 requests in a run. */
const MAX_ODDS_REQUESTS = 12;

export class FreePlanSource implements FixtureSource {
  private readonly api: ApiFootballSource;
  private readonly days = new Map<string, Promise<ApiFixture[]>>();
  private oddsRequests = 0;
  private nextRequestAt = 0;

  constructor(
    apiKey: string,
    private readonly now: Date,
    fetchFn: typeof fetch = fetch,
    private readonly intervalMs = REQUEST_INTERVAL_MS,
  ) {
    this.api = new ApiFootballSource(apiKey, async (input, init) => {
      await this.waitForTurn();
      // The timeout of the original signal has been running while waiting.
      return fetchFn(input, { ...init, signal: AbortSignal.timeout(10_000) });
    });
  }

  /** Days outside the plan are empty instead of failing the whole run. */
  fixturesOn(date: string): Promise<ApiFixture[]> {
    if (![-1, 0, 1].some((offset) => this.dateAt(offset) === date)) {
      return Promise.resolve([]);
    }
    let day = this.days.get(date);
    if (!day) {
      day = this.api.fixturesOn(date);
      this.days.set(date, day);
    }
    return day;
  }

  /** Searches the available days; a match moved further away is not found. */
  async fixturesById(ids: number[]): Promise<ApiFixture[]> {
    const wanted = new Set(ids);
    const found: ApiFixture[] = [];
    for (const offset of [0, -1, 1]) {
      if (found.length === wanted.size) break;
      const day = await this.fixturesOn(this.dateAt(offset));
      found.push(...day.filter((item) => wanted.has(item.fixture?.id)));
    }
    return found;
  }

  /** One "page" is one not started match, because odds are asked per match. */
  async odds(
    leagueId: number,
    _season: number,
    page: number,
  ): Promise<OddsPage> {
    const matches = [
      ...await this.fixturesOn(this.dateAt(0)),
      ...await this.fixturesOn(this.dateAt(1)),
    ].filter((item) =>
      item.league?.id === leagueId && item.fixture?.status?.short === "NS"
    );
    const match = matches[page - 1];
    if (!match || this.oddsRequests >= MAX_ODDS_REQUESTS) {
      return { items: [], totalPages: 0 };
    }
    this.oddsRequests++;
    const items = await this.api.oddsOf(match.fixture.id);
    return { items, totalPages: matches.length };
  }

  private dateAt(offset: number): string {
    return new Date(this.now.getTime() + offset * DAY_MS)
      .toISOString().slice(0, 10);
  }

  private async waitForTurn(): Promise<void> {
    const wait = this.nextRequestAt - Date.now();
    this.nextRequestAt = Math.max(Date.now(), this.nextRequestAt) +
      this.intervalMs;
    if (wait > 0) await new Promise((resolve) => setTimeout(resolve, wait));
  }
}
