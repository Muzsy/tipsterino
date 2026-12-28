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
/** A day is not filled with a match that begins sooner. */
const MIN_NOTICE_MS = 60 * 60 * 1000;

export interface ClubRow {
  id: number;
  name: string;
}

/** A day that has too few matches with odds. */
export interface ShortDay {
  from: Date;
  to: Date;
  missing: number;
}

export interface FixtureStore {
  /** Leagues whose every match is offered. */
  enabledLeagueIds(): Promise<number[]>;
  /** Leagues that fill the short days, in this order. */
  reserveLeagueIds(): Promise<number[]>;
  /** Stored matches of the reserve leagues from then on, in any status. */
  offeredReserveIds(from: Date): Promise<number[]>;
  /** Counted from the stored matches. */
  shortDays(): Promise<ShortDay[]>;
  /** Leagues of both kinds whose odds were downloaded long enough ago. */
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
  const reserveIds = await store.reserveLeagueIds();
  const fixtures = new Map<number, FixtureRow>();
  /** Matches of the reserve leagues that are not offered. */
  const spare = new Map<number, FixtureRow>();
  const collect = (items: ApiFixture[]) => {
    for (const item of items) {
      const rows = leagueIds.has(item.league?.id)
        ? fixtures
        : reserveIds.includes(item.league?.id)
        ? spare
        : null;
      const row = rows && toFixtureRow(item, now);
      if (row) rows.set(row.id, row);
    }
  };

  const today = Date.parse(now.toISOString().slice(0, 10));
  const expected = new Set<number>();
  for (let day = 0; day < DAYS; day++) {
    const from = new Date(today + day * DAY_MS);
    const to = new Date(from.getTime() + DAY_MS);
    // One request for every league of the world.
    const items = await attempt(() =>
      source.fixturesOn(from.toISOString().slice(0, 10))
    );
    if (items === null) continue;
    collect(items);
    for (const id of await store.openFixtureIds(from, to)) expected.add(id);
  }

  // A stored match that left its day was moved, possibly beyond the window.
  const moved = [...expected]
    .filter((id) => !fixtures.has(id) && !spare.has(id));
  for (let i = 0; i < moved.length; i += MAX_IDS_PER_CALL) {
    const items = await attempt(() =>
      source.fixturesById(moved.slice(i, i + MAX_IDS_PER_CALL))
    );
    if (items) collect(items);
  }

  const offer = (id: number) => {
    const row = spare.get(id);
    if (row) fixtures.set(id, row);
    spare.delete(id);
  };
  // What was offered once stays, however many matches its day has now.
  expected.forEach(offer);
  (await store.offeredReserveIds(new Date(today))).forEach(offer);

  if (fixtures.size > 0) {
    const rows = [...fixtures.values()];
    await store.saveFixtures(rows);
    await store.saveClubs(clubsOf(rows));
  }

  const oddsDue = new Set(await store.oddsDueLeagueIds());
  /** By match, also of those that are not offered. */
  const odds = new Map<number, OddsRow>();
  const asked = new Set<string>();
  const synced = new Set<number>();
  const failed = new Set<number>();
  const downloadOdds = async (rows: Iterable<FixtureRow>) => {
    for (const { status, league_id: leagueId, season } of rows) {
      const key = `${leagueId}/${season}`;
      if (status !== "NS" || !oddsDue.has(leagueId) || asked.has(key)) continue;
      asked.add(key);
      synced.add(leagueId);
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
          const id = item.fixture?.id;
          if (!fixtures.has(id) && !spare.has(id)) continue;
          const row = toOddsRow(item, now);
          if (row) odds.set(row.fixture_id, row);
        }
      }
    }
  };
  const saveOdds = async (rows: Iterable<FixtureRow>) => {
    const offered = [...rows].flatMap(({ id }) => odds.get(id) ?? []);
    if (offered.length > 0) await store.saveOdds(offered);
    return offered.length;
  };

  await downloadOdds(fixtures.values());
  let savedOdds = await saveOdds(fixtures.values());

  // After a failure a day may only look short, and what is offered stays.
  if (reserveIds.length > 0 && errors.length === 0) {
    const chosen: FixtureRow[] = [];
    const earliest = now.getTime() + MIN_NOTICE_MS;
    for (const { from, to, missing } of await store.shortDays()) {
      let left = missing;
      for (const leagueId of reserveIds) {
        if (left <= 0) break;
        const rows = [...spare.values()].filter((row) => {
          const kickoff = Date.parse(row.kickoff_at);
          return row.league_id === leagueId && row.status === "NS" &&
            kickoff >= Math.max(from.getTime(), earliest) &&
            kickoff < to.getTime();
        });
        await downloadOdds(rows);
        // All of the league's matches of the day, not a random part of them.
        const playable = rows.filter((row) => odds.has(row.id));
        chosen.push(...playable);
        left -= playable.length;
      }
    }
    if (chosen.length > 0) {
      await store.saveFixtures(chosen);
      await store.saveClubs(clubsOf(chosen));
      savedOdds += await saveOdds(chosen);
      chosen.forEach((row) => offer(row.id));
    }
  }

  // A failed league is asked again in the next run.
  failed.forEach((leagueId) => synced.delete(leagueId));
  if (synced.size > 0) await store.markOddsSynced([...synced], now);

  return { fixtures: fixtures.size, odds: savedOdds, errors };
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
