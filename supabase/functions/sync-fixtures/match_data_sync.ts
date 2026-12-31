// Downloads what the database says is due: match details, league tables, crests.

import {
  type FixtureRow,
  MAX_IDS_PER_CALL,
  toFixtureRow,
} from "./api_football.ts";
import {
  type FixtureAbsencesRow,
  type FixtureDetailsRow,
  isUsableCrest,
  type LeagueTableRow,
  type MatchDataSource,
  type Prediction,
  toAbsenceRows,
  toDetailsRow,
  toPrediction,
  toScorerRows,
  toStandingRows,
} from "./match_data.ts";

export interface MatchDataStore {
  /** Each call marks what it returns as asked for. */
  detailsDue(): Promise<number[]>;
  absencesDue(): Promise<number[]>;
  predictionsDue(): Promise<number[]>;
  tablesDue(): Promise<{ league_id: number; season: number }[]>;
  /** The final tables of the season before, each only once. */
  previousTablesDue(): Promise<{ league_id: number; season: number }[]>;
  crestsDue(): Promise<number[]>;
  saveFixtures(rows: FixtureRow[]): Promise<void>;
  saveDetails(rows: FixtureDetailsRow[]): Promise<void>;
  saveAbsences(rows: FixtureAbsencesRow[]): Promise<void>;
  savePrediction(fixtureId: number, prediction: Prediction): Promise<void>;
  saveTable(row: LeagueTableRow): Promise<void>;
  savePreviousTable(row: LeagueTableRow): Promise<void>;
  saveCrest(clubId: number, image: Uint8Array): Promise<void>;
}

export interface MatchDataResult {
  saved: number;
  errors: string[];
}

/** One failure is reported and does not stop the others. */
async function forEach<T>(
  items: T[],
  work: (item: T) => Promise<number>,
): Promise<MatchDataResult> {
  const result: MatchDataResult = { saved: 0, errors: [] };
  for (const item of items) {
    try {
      result.saved += await work(item);
    } catch (error) {
      result.errors.push(
        error instanceof Error ? error.message : String(error),
      );
    }
  }
  return result;
}

/** As many matches together as the API accepts in one call. */
function inBatches(ids: number[]): number[][] {
  const batches: number[][] = [];
  for (let i = 0; i < ids.length; i += MAX_IDS_PER_CALL) {
    batches.push(ids.slice(i, i + MAX_IDS_PER_CALL));
  }
  return batches;
}

export async function syncDetails(
  source: MatchDataSource,
  store: MatchDataStore,
  now: Date,
): Promise<MatchDataResult> {
  return forEach(inBatches(await store.detailsDue()), async (batch) => {
    const usable = (await source.detailedFixtures(batch)).flatMap((item) => {
      const fixture = toFixtureRow(item, now);
      return fixture ? [{ fixture, details: toDetailsRow(item, now) }] : [];
    });
    if (usable.length === 0) return 0;
    // The same answer has the result too, also of matches without a tip.
    await store.saveFixtures(usable.map(({ fixture }) => fixture));
    await store.saveDetails(usable.map(({ details }) => details));
    return usable.length;
  });
}

export async function syncAbsences(
  source: MatchDataSource,
  store: MatchDataStore,
  now: Date,
): Promise<MatchDataResult> {
  return forEach(inBatches(await store.absencesDue()), async (batch) => {
    await store.saveAbsences(
      toAbsenceRows(batch, await source.absences(batch), now),
    );
    return batch.length;
  });
}

export async function syncPredictions(
  source: MatchDataSource,
  store: MatchDataStore,
): Promise<MatchDataResult> {
  return forEach(await store.predictionsDue(), async (fixtureId) => {
    const prediction = toPrediction(await source.predictions(fixtureId));
    if (!prediction) return 0;
    await store.savePrediction(fixtureId, prediction);
    return 1;
  });
}

export async function syncTables(
  source: MatchDataSource,
  store: MatchDataStore,
  now: Date,
): Promise<MatchDataResult> {
  const due = [
    ...(await store.tablesDue()).map((table) => ({
      ...table,
      save: (row: LeagueTableRow) => store.saveTable(row),
    })),
    ...(await store.previousTablesDue()).map((table) => ({
      ...table,
      save: (row: LeagueTableRow) => store.savePreviousTable(row),
    })),
  ];
  return forEach(due, async ({ league_id, season, save }) => {
    const standings = toStandingRows(await source.standings(league_id, season));
    const scorers = toScorerRows(await source.scorers(league_id, season));
    // An empty answer must not wipe a table that was there before.
    if (standings.length === 0 && scorers.length === 0) return 0;
    await save({
      league_id,
      season,
      standings,
      scorers,
      synced_at: now.toISOString(),
    });
    return 1;
  });
}

export async function syncCrests(
  source: MatchDataSource,
  store: MatchDataStore,
): Promise<MatchDataResult> {
  return forEach(await store.crestsDue(), async (clubId) => {
    const image = await source.crest(clubId);
    if (!image) return 0;
    if (!isUsableCrest(image)) {
      throw new Error(`Crest of club ${clubId}: not a usable PNG`);
    }
    await store.saveCrest(clubId, image);
    return 1;
  });
}
