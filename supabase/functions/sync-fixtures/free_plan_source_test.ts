import { assertEquals } from "@std/assert";

import { FreePlanSource } from "./free_plan_source.ts";

const NOW = new Date("2026-12-25T10:00:00Z");

function match(id: number, date: string, leagueId = 39) {
  return {
    fixture: { id, date: `${date}T15:00:00+00:00`, status: { short: "NS" } },
    league: { id: leagueId, season: 2026 },
    teams: { home: { name: "Home" }, away: { name: "Away" } },
  };
}

function createSource(
  days: Record<string, ReturnType<typeof match>[]>,
  intervalMs = 0,
) {
  const requests: string[] = [];
  const times: number[] = [];
  const source = new FreePlanSource("key", NOW, (input) => {
    const url = new URL(String(input));
    requests.push(url.pathname + url.search);
    times.push(Date.now());
    const fixture = url.searchParams.get("fixture");
    const response = fixture
      ? [{ fixture: { id: Number(fixture) } }]
      : days[url.searchParams.get("date")!] ?? [];
    return Promise.resolve(Response.json({ errors: [], response }));
  }, intervalMs);
  return { source, requests, times };
}

Deno.test("asks only for the days of the plan, each once", async () => {
  const { source, requests } = createSource({
    "2026-12-26": [match(1, "2026-12-26")],
  });

  assertEquals((await source.fixturesOn("2026-12-26")).length, 1);
  assertEquals((await source.fixturesOn("2026-12-26")).length, 1);
  assertEquals(await source.fixturesOn("2026-12-28"), []);
  assertEquals(requests, ["/fixtures?date=2026-12-26&timezone=UTC"]);
});

Deno.test("finds matches by id without the refused ids parameter", async () => {
  const { source, requests } = createSource({
    "2026-12-24": [match(1, "2026-12-24"), match(2, "2026-12-24")],
    "2026-12-25": [match(3, "2026-12-25")],
  });

  const ids = (await source.fixturesById([1, 3])).map((m) => m.fixture.id);
  assertEquals(ids.sort(), [1, 3]);
  assertEquals(requests.length, 2);

  assertEquals(await source.fixturesById([99]), []);
  assertEquals(requests.length, 3);
});

Deno.test("asks odds match by match, at most 12 times", async () => {
  const { source, requests } = createSource({
    "2026-12-26": Array.from(
      { length: 20 },
      (_, i) => match(i + 1, "2026-12-26"),
    ),
  });

  const first = await source.odds(39, 2026, 1);
  assertEquals(first.totalPages, 20);
  assertEquals(first.items[0].fixture.id, 1);
  for (let page = 2; page <= 20; page++) await source.odds(39, 2026, page);
  assertEquals((await source.odds(39, 2026, 21)).items, []);

  const odds = requests.filter((url) => url.startsWith("/odds"));
  assertEquals(odds.length, 12);
  assertEquals(odds[0], "/odds?fixture=1&bookmaker=7&bet=1");
});

Deno.test("keeps a pause between requests", async () => {
  const { source, times } = createSource({}, 60);
  const start = Date.now();
  await Promise.all([
    source.fixturesOn("2026-12-24"),
    source.fixturesOn("2026-12-25"),
    source.fixturesOn("2026-12-26"),
  ]);
  // Measured from the start: a busy machine can delay any one request, which
  // shortens the gap to the next. 5 ms is for the rounding of the clock.
  assertEquals(times[1] - start >= 55, true);
  assertEquals(times[2] - start >= 115, true);
});
