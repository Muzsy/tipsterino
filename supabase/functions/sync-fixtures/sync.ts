import {
  type ApiFixture,
  type FixtureRow,
  type FixtureSource,
  MAX_IDS_PER_CALL,
  type OddsRow,
  toFixtureRow,
  toOddsRow,
} from "./api_football.ts";

/** The app lists 7 days ahead, which touches 8 calendar days in UTC. */
const DAYS = 8;
const DAY_MS = 24 * 60 * 60 * 1000;
/** Safety stop: one league has about 3 pages of odds (10 matches per page). */
const MAX_ODDS_PAGES = 10;

export interface ClubRow {
  id: number;
  name: string;
}

export interface FixtureStore {
  enabledLeagueIds(): Promise<number[]>;
  /** Enabled leagues whose odds were downloaded long enough ago. */
  oddsDueLeagueIds(): Promise<number[]>;
  /** The odds of the league were downloaded without an error. */
  markOddsSynced(leagueIds: number[], now: Date): Promise<void>;
  /** Not started matches stored with a kickoff in [from, to). */
  openFixtureIds(from: Date, to: Date): Promise<number[]>;
  /** Matches whose result an open tip is waiting for. */
  awaitingResultIds(): Promise<number[]>;
  saveClubs(rows: ClubRow[]): Promise<void>;
  saveFixtures(rows: FixtureRow[]): Promise<void>;
  saveOdds(rows: OddsRow[]): Promise<void>;
}

/** The clubs of the matches, each once. */
export function clubsOf(rows: FixtureRow[]): ClubRow[] {
  const clubs = new Map<number, ClubRow>();
  for (const row of rows) {
    if (row.home_club_id !== null) {
      clubs.set(row.home_club_id, {
        id: row.home_club_id,
        name: row.home_team,
      });
    }
    if (row.away_club_id !== null) {
      clubs.set(row.away_club_id, {
        id: row.away_club_id,
        name: row.away_team,
      });
    }
  }
  return [...clubs.values()];
}

export interface SyncResult {
  fixtures: number;
  odds: number;
  errors: string[];
}

/**
 * Copies the coming week's matches and odds into the store. A failed request
 * is reported and skipped, so it never blocks the other days and leagues. The
 * odds cost a request or more for each league, so they are asked for less often.
 */
export async function syncFixtures(
  source: FixtureSource,
  store: FixtureStore,
  now: Date,
): Promise<SyncResult> {
  const errors: string[] = [];
  const attempt = async <T>(work: () => Promise<T>): Promise<T | null> => {
    try {
      return await work();
    } catch (error) {
      errors.push(error instanceof Error ? error.message : String(error));
      return null;
    }
  };

  const leagueIds = new Set(await store.enabledLeagueIds());
  const fixtures = new Map<number, FixtureRow>();
  const collect = (items: ApiFixture[]) => {
    for (const item of items) {
      if (!leagueIds.has(item.league?.id)) continue;
      const row = toFixtureRow(item, now);
      if (row) fixtures.set(row.id, row);
    }
  };

  const today = Date.parse(now.toISOString().slice(0, 10));
  const expected = new Set<number>();
  for (let day = 0; day < DAYS; day++) {
    const from = new Date(today + day * DAY_MS);
    const to = new Date(from.getTime() + DAY_MS);
    const items = await attempt(() =>
      source.fixturesOn(from.toISOString().slice(0, 10))
    );
    if (items === null) continue;
    collect(items);
    for (const id of await store.openFixtureIds(from, to)) expected.add(id);
  }

  // A stored match that left its day was moved, possibly beyond the window.
  const moved = [...expected].filter((id) => !fixtures.has(id));
  for (let i = 0; i < moved.length; i += MAX_IDS_PER_CALL) {
    const items = await attempt(() =>
      source.fixturesById(moved.slice(i, i + MAX_IDS_PER_CALL))
    );
    if (items) collect(items);
  }

  if (fixtures.size > 0) {
    const rows = [...fixtures.values()];
    await store.saveFixtures(rows);
    await store.saveClubs(clubsOf(rows));
  }

  const oddsDue = new Set(await store.oddsDueLeagueIds());
  const seasons = new Map<string, [number, number]>();
  for (const { status, league_id, season } of fixtures.values()) {
    if (status === "NS" && oddsDue.has(league_id)) {
      seasons.set(`${league_id}/${season}`, [league_id, season]);
    }
  }

  const odds = new Map<number, OddsRow>();
  const failed = new Set<number>();
  for (const [leagueId, season] of seasons.values()) {
    let totalPages = 1;
    for (let page = 1; page <= Math.min(totalPages, MAX_ODDS_PAGES); page++) {
      const result = await attempt(() => source.odds(leagueId, season, page));
      if (result === null) {
        failed.add(leagueId);
        break;
      }
      totalPages = result.totalPages;
      for (const item of result.items) {
        // Odds reach further ahead than the match list.
        if (!fixtures.has(item.fixture?.id)) continue;
        const row = toOddsRow(item, now);
        if (row) odds.set(row.fixture_id, row);
      }
    }
  }
  if (odds.size > 0) await store.saveOdds([...odds.values()]);
  // A failed league is asked again in the next run.
  const synced = new Set(
    [...seasons.values()].map(([leagueId]) => leagueId)
      .filter((leagueId) => !failed.has(leagueId)),
  );
  if (synced.size > 0) await store.markOddsSynced([...synced], now);

  return { fixtures: fixtures.size, odds: odds.size, errors };
}

/**
 * Refreshes the matches that open tips are waiting for. The database settles
 * the tickets from the stored rows on its own schedule.
 */
export async function syncResults(
  source: FixtureSource,
  store: FixtureStore,
  now: Date,
): Promise<{ fixtures: number; errors: string[] }> {
  const errors: string[] = [];
  let fixtures = 0;
  const ids = await store.awaitingResultIds();
  for (let i = 0; i < ids.length; i += MAX_IDS_PER_CALL) {
    const wanted = ids.slice(i, i + MAX_IDS_PER_CALL);
    try {
      const rows = (await source.fixturesById(wanted))
        .map((item) => toFixtureRow(item, now))
        .filter((row) => row !== null);
      if (rows.length > 0) await store.saveFixtures(rows);
      fixtures += rows.length;

      const received = new Set(rows.map((row) => row.id));
      const missing = wanted.filter((id) => !received.has(id));
      if (missing.length > 0) {
        errors.push(`No usable data for matches ${missing.join(", ")}`);
      }
    } catch (error) {
      errors.push(error instanceof Error ? error.message : String(error));
    }
  }
  return { fixtures, errors };
}
