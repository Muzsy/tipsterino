import { assertEquals } from "@std/assert";

import { ApiFootballSource, type FixtureRow } from "./api_football.ts";
import {
  type ApiFixtureDetails,
  type FixtureAbsencesRow,
  type FixtureDetailsRow,
  isUsableCrest,
  type LeagueTableRow,
  type Prediction,
  toDetailsRow,
  toScorerRows,
  toStandingRows,
} from "./match_data.ts";
import {
  type MatchDataStore,
  syncAbsences,
  syncCrests,
  syncDetails,
  syncPredictions,
  syncTables,
} from "./match_data_sync.ts";
import { SampleSource } from "./sample_source.ts";

const NOW = new Date("2026-12-26T22:00:00Z");

/** Shortened from a real answer (Newcastle – Manchester City, 2026-12-26). */
function details(id = 1): ApiFixtureDetails {
  const event = (
    minute: number,
    team: number,
    type: string,
    detail: string,
    comments: string | null = null,
  ) => ({
    time: { elapsed: minute, extra: null },
    team: { id: team },
    player: { id: 7, name: "I. Ndiaye" },
    assist: { id: null, name: null },
    type,
    detail,
    comments,
  });
  return {
    fixture: {
      id,
      date: "2026-12-26T17:30:00+00:00",
      status: { short: "FT" },
      referee: "Stuart Attwell",
      venue: { name: "St James' Park", city: "Newcastle upon Tyne" },
    },
    league: { id: 39, season: 2026, round: "Regular Season - 18" },
    teams: {
      home: { id: 34, name: "Newcastle" },
      away: { id: 50, name: "Manchester City" },
    },
    score: {
      halftime: { home: 1, away: 2 },
      fulltime: { home: 1, away: 2 },
    },
    events: [
      event(10, 34, "Goal", "Normal Goal"),
      event(30, 50, "Goal", "Penalty"),
      event(40, 50, "Card", "Yellow Card"),
      event(50, 50, "subst", "Substitution 1"),
      event(120, 50, "Goal", "Penalty", "Penalty Shootout"),
      event(60, 999, "Goal", "Normal Goal"),
      event(61, 34, "Something new", "x"),
    ],
    lineups: [34, 50].map((team) => ({
      team: { id: team },
      formation: "4-1-4-1",
      coach: { name: "Coach" },
      startXI: [{
        player: { id: 1, name: "Keeper", number: 1, pos: "G", grid: "1:1" },
      }],
      substitutes: [{ player: { id: 2, name: null } }],
    })),
    statistics: [34, 50].map((team) => ({
      team: { id: team },
      statistics: [
        { type: "Ball Possession", value: "43%" },
        { type: "expected_goals", value: "1.01" },
        { type: "Red Cards", value: null },
        { type: "Unknown", value: 1 },
      ],
    })),
  };
}

class FakeStore implements MatchDataStore {
  details: FixtureDetailsRow[] = [];
  fixtures: FixtureRow[] = [];
  absences: FixtureAbsencesRow[] = [];
  tables: LeagueTableRow[] = [];
  previousTables: LeagueTableRow[] = [];
  crests = new Map<number, Uint8Array>();
  dueDetails: number[] = [];
  dueAbsences: number[] = [];
  duePredictions: number[] = [];
  predictions = new Map<number, Prediction>();
  dueTables: { league_id: number; season: number }[] = [];
  duePreviousTables: { league_id: number; season: number }[] = [];
  dueCrests: number[] = [];

  detailsDue = () => Promise.resolve(this.dueDetails);
  absencesDue = () => Promise.resolve(this.dueAbsences);
  predictionsDue = () => Promise.resolve(this.duePredictions);
  tablesDue = () => Promise.resolve(this.dueTables);
  previousTablesDue = () => Promise.resolve(this.duePreviousTables);
  crestsDue = () => Promise.resolve(this.dueCrests);
  saveFixtures(rows: FixtureRow[]) {
    this.fixtures.push(...rows);
    return Promise.resolve();
  }
  saveDetails(rows: FixtureDetailsRow[]) {
    this.details.push(...rows);
    return Promise.resolve();
  }
  saveAbsences(rows: FixtureAbsencesRow[]) {
    this.absences.push(...rows);
    return Promise.resolve();
  }
  savePrediction(fixtureId: number, prediction: Prediction) {
    this.predictions.set(fixtureId, prediction);
    return Promise.resolve();
  }
  savePreviousTable(row: LeagueTableRow) {
    this.previousTables.push(row);
    return Promise.resolve();
  }
  saveTable(row: LeagueTableRow) {
    this.tables.push(row);
    return Promise.resolve();
  }
  saveCrest(clubId: number, image: Uint8Array) {
    this.crests.set(clubId, image);
    return Promise.resolve();
  }
}

/** Answers with [respond] and records the addresses. */
function apiSource(respond: (url: URL) => Response) {
  const requests: string[] = [];
  const headers: Headers[] = [];
  const source = new ApiFootballSource("key", (input, init) => {
    const url = new URL(String(input));
    requests.push(url.host + url.pathname + decodeURIComponent(url.search));
    headers.push(new Headers(init?.headers));
    return Promise.resolve(respond(url));
  }, { intervalMs: 0 });
  return { source, requests, headers };
}

Deno.test("keeps what the app can use of a match", () => {
  const row = toDetailsRow(details(), NOW);

  assertEquals(
    row.events.map(({ minute, side, type }) => [minute, side, type]),
    [
      [10, "home", "goal"],
      [30, "away", "penalty"],
      [40, "away", "yellow"],
      [50, "away", "substitution"],
    ],
  );
  assertEquals([row.halftime_home, row.halftime_away], [1, 2]);
  assertEquals(row.round, "Regular Season - 18");
  assertEquals(row.referee, "Stuart Attwell");
  assertEquals(row.lineups?.home.starters[0].grid, "1:1");
  assertEquals(row.lineups?.home.substitutes, []);
  assertEquals(row.statistics?.away, { possession: 43, expected_goals: 1.01 });
});

Deno.test("a match without details gives empty details", () => {
  const item = details();
  delete item.events;
  delete item.statistics;
  item.lineups = [item.lineups![0]];
  item.score.halftime = { home: null, away: null };

  const row = toDetailsRow(item, NOW);

  assertEquals(row.events, []);
  assertEquals(row.statistics, null);
  assertEquals(row.lineups, null, "one team's lineup alone is not shown");
  assertEquals(row.halftime_home, null);
});

Deno.test("an own goal goes to the team that got it, wherever it is listed", () => {
  const ownGoalAt = (team: number) => {
    const item = details();
    // 1–2, of which the second goal of the away team is an own goal.
    item.goals = { home: 1, away: 2 };
    item.events!.push({
      ...item.events![0],
      team: { id: team },
      detail: "Own Goal",
    });
    return toDetailsRow(item, NOW).events.at(-1);
  };

  for (const team of [34, 50]) {
    assertEquals(ownGoalAt(team)?.type, "own_goal");
    assertEquals(ownGoalAt(team)?.side, "away");
  }
});

Deno.test("keeps who is absent, but not what the matter is", async () => {
  const absence = (
    fixture: number,
    id: number,
    type: string,
    reason: string,
  ) => ({
    player: { id, name: `Player ${id}`, type, reason },
    team: { id: 34 },
    fixture: { id: fixture },
  });
  const { source, requests } = apiSource(() =>
    Response.json({
      errors: [],
      response: [
        absence(1, 7, "Missing Fixture", "Broken ankle"),
        absence(1, 7, "Missing Fixture", "Broken ankle"),
        absence(1, 8, "Questionable", "Knock"),
        absence(1, 9, "Missing Fixture", "Red Card"),
        absence(1, 10, "Something new", "x"),
      ],
    })
  );
  const store = new FakeStore();
  store.dueAbsences = [1, 2];

  const result = await syncAbsences(source, store, NOW);

  assertEquals(result, { saved: 2, errors: [] });
  assertEquals(requests, ["v3.football.api-sports.io/injuries?ids=1-2"]);
  assertEquals(
    store.absences[0].players.map((player) => [
      player.player_id,
      player.is_doubtful,
      player.is_suspended,
    ]),
    [[7, false, false], [8, true, false], [9, false, true]],
  );
  assertEquals(JSON.stringify(store.absences).includes("ankle"), false);
  assertEquals(store.absences[1].players, [], "nobody is absent any more");
});

Deno.test("reads the table and what a place is worth", () => {
  const all = {
    played: 18,
    win: 10,
    draw: 5,
    lose: 3,
    goals: { for: 30, against: 12 },
  };
  const team = (rank: number, description: string | null) => ({
    rank,
    team: { id: rank, name: `Club ${rank}` },
    points: 35,
    group: "NB I",
    form: "WWDLW",
    description,
    all,
    home: { ...all, win: 7, goals: { for: 21, against: 4 } },
  });

  const rows = toStandingRows([{
    league: {
      standings: [[
        team(1, "Promotion - Champions League (Qualification)"),
        team(2, "Conference League (Qualification)"),
        team(3, null),
        team(4, "Relegation"),
      ]],
    },
  }]);

  assertEquals(
    rows.map((row) => row.zone),
    ["promotion", "promotion", null, "relegation"],
  );
  assertEquals([rows[0].won, rows[0].goals_against], [10, 12]);
  assertEquals([rows[0].home_won, rows[0].home_goals], [7, 21]);
  assertEquals(rows[0].away_goals, null, "not split");
  assertEquals(toStandingRows([]), []);
});

Deno.test("reads the scorers without the ones who have no goal", () => {
  const scorer = (total: number | null) => ({
    player: { id: 1, name: "T. Douvikas" },
    statistics: [{
      team: { id: 895, name: "Como" },
      games: { appearences: 8 },
      goals: { total, assists: null },
      penalty: { scored: 2 },
    }],
  });

  assertEquals(toScorerRows([scorer(7), scorer(null)]), [{
    player_id: 1,
    player: "T. Douvikas",
    club_id: 895,
    club: "Como",
    goals: 7,
    assists: 0,
    penalties: 2,
    matches: 8,
  }]);
});

Deno.test("asks for details 20 matches at a time", async () => {
  const { source, requests } = apiSource((url) => {
    const ids = url.searchParams.get("ids")!.split("-").map(Number);
    // The second batch fails and must not lose the first one.
    return ids.includes(25)
      ? new Response("", { status: 403 })
      : Response.json({ errors: [], response: ids.map((id) => details(id)) });
  });
  const store = new FakeStore();
  store.dueDetails = Array.from({ length: 25 }, (_, i) => i + 1);

  const result = await syncDetails(source, store, NOW);

  assertEquals(result.saved, 20);
  assertEquals(result.errors.length, 1);
  assertEquals(requests.length, 2);
  assertEquals(store.details.length, 20);
  assertEquals(store.fixtures[0].home_goals, 1);
});

Deno.test("an empty answer leaves the stored table alone", async () => {
  const { source, requests } = apiSource(() =>
    Response.json({ errors: [], response: [] })
  );
  const store = new FakeStore();
  store.dueTables = [{ league_id: 271, season: 2026 }];

  assertEquals(await syncTables(source, store, NOW), { saved: 0, errors: [] });
  assertEquals(store.tables, []);
  assertEquals(requests, [
    "v3.football.api-sports.io/standings?league=271&season=2026",
    "v3.football.api-sports.io/players/topscorers?league=271&season=2026",
  ]);
});

Deno.test("downloads crests without the key and refuses other files", async () => {
  const png = await new SampleSource(NOW).crest(1);
  const { source, requests, headers } = apiSource((url) => {
    if (url.pathname.endsWith("/2.png")) {
      return new Response("", { status: 404 });
    }
    if (url.pathname.endsWith("/3.png")) return new Response("<html>");
    return new Response(png.slice());
  });
  const store = new FakeStore();
  store.dueCrests = [1, 2, 3];

  const result = await syncCrests(source, store);

  assertEquals(result, {
    saved: 1,
    errors: ["Crest of club 3: not a usable PNG"],
  });
  assertEquals(store.crests.get(1), png);
  assertEquals(requests[0], "media.api-sports.io/football/teams/1.png");
  assertEquals(headers[0].has("x-apisports-key"), false);
  assertEquals(isUsableCrest(new Uint8Array(200_001)), false);
});

Deno.test("predictions: one call a match, unusable ones are left out", async () => {
  const percents: Record<string, unknown> = {
    "1": { home: "45%", draw: "45%", away: "10%" },
    "2": { home: null, draw: null, away: null },
    "3": { home: "0%", draw: "0%", away: "0%" },
  };
  const { source, requests } = apiSource((url) => {
    const percent = percents[url.searchParams.get("fixture")!];
    return Response.json({
      errors: [],
      response: percent ? [{ predictions: { percent } }] : [],
    });
  });
  const store = new FakeStore();
  store.duePredictions = [1, 2, 3, 4];

  assertEquals(await syncPredictions(source, store), { saved: 1, errors: [] });
  assertEquals([...store.predictions], [[1, { home: 45, draw: 45, away: 10 }]]);
  assertEquals(requests.length, 4);
});

Deno.test("sample data fills every part", async () => {
  const source = new SampleSource(NOW);
  const store = new FakeStore();
  const matches = await source.fixturesOn("2026-12-25");
  store.dueDetails = matches.map((match) => match.fixture.id);
  store.dueAbsences = store.dueDetails.slice(0, 1);
  store.dueTables = [{ league_id: 271, season: 2026 }];

  assertEquals((await syncAbsences(source, store, NOW)).saved, 1);
  assertEquals(store.absences[0].players.length, 3);
  assertEquals((await syncDetails(source, store, NOW)).errors, []);
  store.duePreviousTables = [{ league_id: 271, season: 2025 }];
  assertEquals(await syncTables(source, store, NOW), { saved: 2, errors: [] });
  assertEquals(store.previousTables.map((row) => row.season), [2025]);
  store.duePredictions = store.dueAbsences;
  assertEquals((await syncPredictions(source, store)).saved, 1);

  assertEquals(store.details.some((row) => row.events.length > 0), true);
  assertEquals(store.details.some((row) => row.lineups !== null), true);
  assertEquals(store.tables[0].standings.length, 6);
  assertEquals(store.tables[0].scorers.length, 6);
});
