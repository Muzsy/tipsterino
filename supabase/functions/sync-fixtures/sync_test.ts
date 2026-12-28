import { assertEquals, assertRejects } from "@std/assert";

import {
  type ApiFixture,
  ApiFootballSource,
  type ApiOdds,
  type FixtureRow,
  type FixtureSource,
  type OddsRow,
  toFixtureRow,
  toOddsRow,
} from "./api_football.ts";
import { SampleSource } from "./sample_source.ts";
import {
  type ClubRow,
  type FixtureStore,
  syncFixtures,
  syncResults,
} from "./sync.ts";

const NOW = new Date("2026-12-25T10:00:00Z");

function finished(
  id: number,
  status: string,
  home: number | null,
  away: number | null,
): ApiFixture {
  const item = fixture(id, "2026-12-24T15:00:00+00:00");
  item.fixture.status.short = status;
  item.score.fulltime = { home, away };
  return item;
}

function fixture(id: number, date: string, leagueId = 39): ApiFixture {
  return {
    fixture: { id, date, status: { short: "NS" } },
    league: { id: leagueId, season: 2026 },
    teams: { home: { name: "Home FC" }, away: { name: "Away FC" } },
    score: { fulltime: { home: null, away: null } },
  };
}

function odds(id: number, home = "1.85"): ApiOdds {
  return {
    fixture: { id },
    update: "2026-12-25T09:00:00+00:00",
    bookmakers: [{
      id: 7,
      bets: [{
        id: 1,
        values: [
          { value: "Home", odd: home },
          { value: "Draw", odd: "3.40" },
          { value: "Away", odd: "4.20" },
        ],
      }],
    }],
  };
}

class FakeSource implements FixtureSource {
  days: Record<string, ApiFixture[]> = {};
  byId: ApiFixture[] = [];
  oddsPages: ApiOdds[][] = [[]];
  failDate?: string;
  failId?: number;
  failOddsLeague?: number;
  oddsLeagues: number[] = [];
  /** Instead of the pages, for the leagues listed here. */
  oddsByLeague: Record<number, ApiOdds[]> = {};
  requestedIds: number[][] = [];

  fixturesOn(date: string) {
    if (date === this.failDate) return Promise.reject(new Error("day failed"));
    return Promise.resolve(this.days[date] ?? []);
  }
  fixturesById(ids: number[]) {
    this.requestedIds.push(ids);
    if (this.failId && ids.includes(this.failId)) {
      return Promise.reject(new Error("ids failed"));
    }
    return Promise.resolve(
      this.byId.filter((item) => ids.includes(item.fixture.id)),
    );
  }
  odds(leagueId: number, _season: number, page: number) {
    this.oddsLeagues.push(leagueId);
    if (leagueId === this.failOddsLeague) {
      return Promise.reject(new Error("odds failed"));
    }
    const items = this.oddsByLeague[leagueId];
    if (items) return Promise.resolve({ items, totalPages: 1 });
    return Promise.resolve({
      items: this.oddsPages[page - 1],
      totalPages: this.oddsPages.length,
    });
  }
}

class FakeStore implements FixtureStore {
  fixtures = new Map<number, FixtureRow>();
  odds = new Map<number, OddsRow>();
  clubs = new Map<number, string>();
  awaiting: number[] = [];
  oddsDue: number[];

  threshold = 0;

  constructor(
    private readonly leagueIds = [39],
    private readonly reserveIds: number[] = [],
  ) {
    this.oddsDue = [...leagueIds, ...reserveIds];
  }

  reserveLeagueIds() {
    return Promise.resolve(this.reserveIds);
  }
  offeredReserveIds(from: Date) {
    return Promise.resolve(
      [...this.fixtures.values()].filter((row) =>
        this.reserveIds.includes(row.league_id) &&
        new Date(row.kickoff_at) >= from
      ).map((row) => row.id),
    );
  }
  /** Only today, 25 December, which is enough here. */
  shortDays() {
    const from = new Date("2026-12-25T00:00:00Z");
    const to = new Date("2026-12-26T00:00:00Z");
    const count =
      [...this.fixtures.values()].filter((row) =>
        this.odds.has(row.id) && new Date(row.kickoff_at) >= from &&
        new Date(row.kickoff_at) < to
      ).length;
    const missing = this.threshold - count;
    return Promise.resolve(missing > 0 ? [{ from, to, missing }] : []);
  }

  oddsDueLeagueIds() {
    return Promise.resolve(this.oddsDue);
  }
  markOddsSynced(leagueIds: number[]) {
    this.oddsDue = this.oddsDue.filter((id) => !leagueIds.includes(id));
    return Promise.resolve();
  }

  enabledLeagueIds() {
    return Promise.resolve(this.leagueIds);
  }
  openFixtureIds(from: Date, to: Date) {
    return Promise.resolve(
      [...this.fixtures.values()].filter((row) => {
        const kickoff = new Date(row.kickoff_at);
        return row.status === "NS" && kickoff >= from && kickoff < to;
      }).map((row) => row.id),
    );
  }
  awaitingResultIds() {
    return Promise.resolve(this.awaiting);
  }
  saveFixtures(rows: FixtureRow[]) {
    rows.forEach((row) => this.fixtures.set(row.id, row));
    return Promise.resolve();
  }
  saveClubs(rows: ClubRow[]) {
    rows.forEach((row) => this.clubs.set(row.id, row.name));
    return Promise.resolve();
  }
  saveOdds(rows: OddsRow[]) {
    rows.forEach((row) => this.odds.set(row.fixture_id, row));
    return Promise.resolve();
  }
}

Deno.test("stores the clubs of the matches once", async () => {
  const source = new FakeSource();
  const first = fixture(1, "2026-12-26T15:00:00+00:00");
  first.teams = { home: { id: 10, name: "A" }, away: { id: 11, name: "B" } };
  const second = fixture(2, "2026-12-26T17:00:00+00:00");
  second.teams = { home: { id: 11, name: "B" }, away: { name: "No id" } };
  source.days["2026-12-26"] = [first, second];
  const store = new FakeStore();

  await syncFixtures(source, store, NOW);

  assertEquals([...store.clubs], [[10, "A"], [11, "B"]]);
  assertEquals(store.fixtures.get(2)?.away_club_id, null);
});

Deno.test("stores enabled leagues and every odds page", async () => {
  const source = new FakeSource();
  source.days["2026-12-26"] = [
    fixture(1, "2026-12-26T15:00:00+00:00"),
    fixture(2, "2026-12-26T17:00:00+00:00"),
    fixture(3, "2026-12-26T17:00:00+00:00", 999),
  ];
  source.oddsPages = [[odds(1)], [odds(2), odds(500)]];
  const store = new FakeStore();

  const result = await syncFixtures(source, store, NOW);

  assertEquals(result, { fixtures: 2, odds: 2, errors: [] });
  assertEquals([...store.fixtures.keys()], [1, 2]);
  assertEquals([...store.odds.keys()], [1, 2]);
});

Deno.test("asks for odds only when due, and again after a failure", async () => {
  const source = new FakeSource();
  source.days["2026-12-26"] = [
    fixture(1, "2026-12-26T15:00:00+00:00", 39),
    fixture(2, "2026-12-26T15:00:00+00:00", 40),
  ];
  source.failOddsLeague = 40;
  const store = new FakeStore([39, 40, 41]);

  const result = await syncFixtures(source, store, NOW);
  assertEquals(result.errors, ["odds failed"]);
  assertEquals(source.oddsLeagues, [39, 40]);
  // Without a match nothing was asked, so 41 stays due.
  assertEquals(store.oddsDue, [40, 41]);

  source.failOddsLeague = undefined;
  await syncFixtures(source, store, NOW);
  assertEquals(source.oddsLeagues, [39, 40, 40]);
  assertEquals(store.fixtures.size, 2);
});

/** One known match today, and three reserve leagues with matches. */
function shortDay() {
  const source = new FakeSource();
  source.days["2026-12-25"] = [
    fixture(1, "2026-12-25T18:00:00+00:00"),
    fixture(21, "2026-12-25T10:30:00+00:00", 103),
    fixture(22, "2026-12-25T17:00:00+00:00", 103),
    fixture(31, "2026-12-25T17:00:00+00:00", 113),
    fixture(32, "2026-12-25T19:00:00+00:00", 113),
    fixture(41, "2026-12-25T17:00:00+00:00", 79),
  ];
  source.days["2026-12-26"] = [
    fixture(33, "2026-12-26T17:00:00+00:00", 113),
  ];
  source.oddsByLeague = {
    39: [odds(1)],
    103: [odds(21)],
    113: [odds(31), odds(32), odds(33)],
    79: [odds(41)],
  };
  const store = new FakeStore([39], [103, 113, 79]);
  store.threshold = 2;
  return { source, store };
}

Deno.test("a short day is filled from the reserve leagues in their order", async () => {
  const { source, store } = shortDay();
  const result = await syncFixtures(source, store, NOW);

  // 21 begins too soon and 22 has no odds, so the second league helps out, with
  // all its matches of the day.
  assertEquals([...store.fixtures.keys()], [1, 31, 32]);
  assertEquals([...store.odds.keys()], [1, 31, 32]);
  assertEquals(source.oddsLeagues, [39, 103, 113]);
  assertEquals(result, { fixtures: 3, odds: 3, errors: [] });
  assertEquals(store.oddsDue, [79]);
});

Deno.test("a day with enough matches asks nothing of the reserve leagues", async () => {
  const { source, store } = shortDay();
  store.threshold = 1;
  await syncFixtures(source, store, NOW);
  assertEquals([...store.fixtures.keys()], [1]);
  assertEquals(source.oddsLeagues, [39]);
});

Deno.test("an offered reserve match stays and is refreshed", async () => {
  const { source, store } = shortDay();
  await syncFixtures(source, store, NOW);

  store.threshold = 0;
  store.oddsDue = [39, 103, 113, 79];
  source.oddsLeagues = [];
  source.oddsByLeague[113] = [odds(31, "2.50")];
  source.days["2026-12-25"][3].fixture.status.short = "1H";
  source.days["2026-12-25"][4].fixture.date = "2026-12-25T20:00:00+00:00";
  await syncFixtures(source, store, NOW);

  assertEquals([...store.fixtures.keys()], [1, 31, 32]);
  assertEquals(store.fixtures.get(31)?.status, "1H");
  assertEquals(store.fixtures.get(32)?.kickoff_at, "2026-12-25T20:00:00.000Z");
  assertEquals(store.odds.get(31)?.home, 2.5);
  assertEquals(source.oddsLeagues, [39, 113]);
});

Deno.test("nothing is filled after a failure", async () => {
  const { source, store } = shortDay();
  source.failOddsLeague = 39;
  await syncFixtures(source, store, NOW);
  assertEquals([...store.fixtures.keys()], [1]);
});

Deno.test("follows a match moved beyond the listed week", async () => {
  const source = new FakeSource();
  const store = new FakeStore();
  source.days["2026-12-26"] = [fixture(1, "2026-12-26T15:00:00+00:00")];
  await syncFixtures(source, store, NOW);
  assertEquals(source.requestedIds, []);

  source.days = {};
  source.byId = [fixture(1, "2027-02-10T19:00:00+00:00")];
  await syncFixtures(source, store, NOW);

  assertEquals(source.requestedIds, [[1]]);
  assertEquals(store.fixtures.get(1)?.kickoff_at, "2027-02-10T19:00:00.000Z");
});

Deno.test("a failed day is reported and does not stop the others", async () => {
  const source = new FakeSource();
  const store = new FakeStore();
  source.days["2026-12-25"] = [fixture(1, "2026-12-25T15:00:00+00:00")];
  await syncFixtures(source, store, NOW);

  source.failDate = "2026-12-25";
  source.days["2026-12-26"] = [fixture(2, "2026-12-26T15:00:00+00:00")];
  const result = await syncFixtures(source, store, NOW);

  assertEquals(result.errors, ["day failed"]);
  assertEquals([...store.fixtures.keys()], [1, 2]);
  // The match of the failed day is unknown, not moved.
  assertEquals(source.requestedIds, []);
});

Deno.test("results: asks for the awaited matches only, 20 at a time", async () => {
  const source = new FakeSource();
  // The league is not checked: tickets outlive a disabled league.
  const store = new FakeStore([]);
  store.awaiting = Array.from({ length: 41 }, (_, i) => i + 1);
  source.byId = store.awaiting.map((id) => finished(id, "FT", 2, 1));

  assertEquals(await syncResults(source, store, NOW), {
    fixtures: 41,
    errors: [],
  });
  assertEquals(source.requestedIds.map((ids) => ids.length), [20, 20, 1]);
  assertEquals(store.fixtures.get(41)?.home_goals, 2);
  assertEquals(store.fixtures.get(41)?.away_goals, 1);
});

Deno.test("results: a failure or a missing match does not stop the others", async () => {
  const source = new FakeSource();
  const store = new FakeStore();
  store.awaiting = Array.from({ length: 41 }, (_, i) => i + 1);
  source.failId = 1;
  source.byId = store.awaiting.filter((id) => id !== 30)
    .map((id) => finished(id, "FT", 0, 0));

  const result = await syncResults(source, store, NOW);

  assertEquals(result, {
    fixtures: 20,
    errors: ["ids failed", "No usable data for matches 30"],
  });
  assertEquals(store.fixtures.has(41), true);
});

Deno.test("the result is the regular time score of a finished match", () => {
  const goals = (item: ApiFixture) => {
    const row = toFixtureRow(item, NOW)!;
    return [row.home_goals, row.away_goals];
  };
  for (const status of ["FT", "AET", "PEN"]) {
    assertEquals(goals(finished(1, status, 1, 0)), [1, 0]);
  }
  for (const status of ["NS", "2H", "ET", "SUSP", "ABD", "AWD", "WO"]) {
    assertEquals(goals(finished(1, status, 1, 0)), [null, null]);
  }
  assertEquals(goals(finished(1, "FT", 1, null)), [null, null]);
  assertEquals(
    goals({ ...finished(1, "FT", 1, 0), score: undefined! }),
    [null, null],
  );
});

Deno.test("skips incomplete matches and odds", () => {
  assertEquals(toFixtureRow(fixture(1, "not a date"), NOW), null);
  assertEquals(toFixtureRow({} as ApiFixture, NOW), null);

  assertEquals(toOddsRow(odds(1), NOW)?.home, 1.85);
  assertEquals(toOddsRow(odds(1, "1.00"), NOW), null);
  assertEquals(toOddsRow(odds(1, "n/a"), NOW), null);

  const otherBookmaker = odds(1);
  otherBookmaker.bookmakers[0].id = 8;
  assertEquals(toOddsRow(otherBookmaker, NOW), null);
});

function sourceAnswering(...answers: Response[]) {
  const urls: string[] = [];
  const source = new ApiFootballSource("key", (input) => {
    urls.push(String(input));
    return Promise.resolve(answers.shift()!);
  }, { intervalMs: 0, retryDelayMs: 0, rateLimitDelaysMs: [0, 0] });
  return { source, urls };
}

Deno.test("API errors sent with HTTP 200 are errors", async () => {
  const { source } = sourceAnswering(
    Response.json({ errors: { token: "Missing key" }, response: [] }),
  );
  await assertRejects(
    () => source.fixturesOn("2026-12-25"),
    Error,
    "token: Missing key",
  );
});

const emptyAnswer = () => Response.json({ errors: [], response: [] });

Deno.test("a server error is repeated once", async () => {
  const { source, urls } = sourceAnswering(
    new Response("", { status: 500 }),
    emptyAnswer(),
  );
  assertEquals(await source.fixturesOn("2026-12-25"), []);
  assertEquals(urls.length, 2);
});

Deno.test("a request refused for its pace is repeated, in both of its forms", async () => {
  const { source, urls } = sourceAnswering(
    new Response("", { status: 429 }),
    Response.json({
      errors: {
        rateLimit:
          "Too many requests. You have exceeded the limit of requests per minute of your subscription.",
      },
      response: [],
    }),
    emptyAnswer(),
  );
  assertEquals(await source.fixturesOn("2026-12-25"), []);
  assertEquals(urls.length, 3);
});

Deno.test("when waiting does not help, the rest of the run does not wait", async () => {
  const refusals = Array.from(
    { length: 4 },
    () => new Response("", { status: 429 }),
  );
  const { source, urls } = sourceAnswering(...refusals);
  await assertRejects(
    () => source.fixturesOn("2026-12-25"),
    Error,
    "too many requests",
  );
  assertEquals(urls.length, 3);
  await assertRejects(() => source.fixturesOn("2026-12-26"));
  assertEquals(urls.length, 4);
});

Deno.test("a used up daily quota is not asked again", async () => {
  const { source, urls } = sourceAnswering(
    Response.json({
      errors: {
        requests: "You have reached the request limit for the day",
      },
      response: [],
    }),
  );
  await assertRejects(() => source.fixturesOn("2026-12-25"));
  assertEquals(urls.length, 1);
});

Deno.test("requests keep their distance", async () => {
  const times: number[] = [];
  const source = new ApiFootballSource("key", () => {
    times.push(Date.now());
    return Promise.resolve(emptyAnswer());
  }, { intervalMs: 50 });
  for (let i = 0; i < 3; i++) await source.fixturesOn("2026-12-25");
  // Timers may fire a little early.
  assertEquals(times[2] - times[0] >= 95, true);
});

Deno.test("sample data is stable and has missing, recent and long unchanged odds", async () => {
  const store = new FakeStore([271, 2, 39, 140, 135, 78, 61]);

  const first = await syncFixtures(new SampleSource(NOW), store, NOW);
  store.oddsDue = [271, 2, 39, 140, 135, 78, 61];
  const second = await syncFixtures(new SampleSource(NOW), store, NOW);

  assertEquals(first.errors, []);
  assertEquals(first, second);
  assertEquals(store.fixtures.size, first.fixtures);

  const oldBefore = NOW.getTime() - 24 * 60 * 60 * 1000;
  const states = new Set(
    [...store.fixtures.values()].map((row) => {
      const updated = store.odds.get(row.id)?.updated_at;
      if (!updated) return "none";
      return Date.parse(updated) < oldBefore ? "old" : "recent";
    }),
  );
  assertEquals([...states].sort(), ["none", "old", "recent"]);
});
