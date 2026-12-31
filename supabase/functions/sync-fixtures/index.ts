// Loads the coming week's matches and 1X2 odds. With {"task": …} it loads instead
// the "results" that open tickets wait for, match "details", player "absences",
// match "predictions", league "tables" or club "crests". Started by cron jobs; see docs/setup/fixtures_sync.md.

// Named in full: a self-hosted server does not read this function's deno.json.
// deno-lint-ignore no-import-prefix
import { createClient } from "npm:@supabase/supabase-js@2.121.0";

import { ApiFootballSource, type FixtureSource } from "./api_football.ts";
import { FreePlanSource } from "./free_plan_source.ts";
import type { MatchDataSource } from "./match_data.ts";
import {
  type MatchDataStore,
  syncAbsences,
  syncCrests,
  syncDetails,
  syncPredictions,
  syncTables,
} from "./match_data_sync.ts";
import { SampleSource } from "./sample_source.ts";
import { type FixtureStore, syncFixtures, syncResults } from "./sync.ts";

function env(name: string): string {
  return Deno.env.get(name)?.trim() ?? "";
}

const TASKS = [
  "fixtures",
  "results",
  "details",
  "absences",
  "predictions",
  "tables",
  "crests",
] as const;
type Task = typeof TASKS[number];
/** The free plan refuses the current season's tables and "ids" requests. */
const PAID_TASKS = ["details", "absences", "tables"];

function createSource(now: Date): FixtureSource {
  const apiKey = env("API_FOOTBALL_KEY");
  const useSample = env("API_FOOTBALL_SAMPLE") === "true";
  // Sample matches must be asked for, and never mix with real ones.
  if (apiKey && useSample) {
    throw new Error("Set API_FOOTBALL_KEY or API_FOOTBALL_SAMPLE, not both");
  }
  const plan = env("API_FOOTBALL_PLAN");
  if (plan !== "" && plan !== "free") {
    throw new Error('API_FOOTBALL_PLAN must be "free" or unset');
  }
  if (apiKey && plan === "free") return new FreePlanSource(apiKey, now);
  if (apiKey) return new ApiFootballSource(apiKey);
  if (useSample) return new SampleSource(now);
  throw new Error("API_FOOTBALL_KEY is not set");
}

function createMatchDataSource(now: Date): MatchDataSource {
  // The crests are on a file server that knows no plans.
  return env("API_FOOTBALL_SAMPLE") === "true"
    ? new SampleSource(now)
    : new ApiFootballSource(env("API_FOOTBALL_KEY"));
}

function createStore(): FixtureStore & MatchDataStore {
  const client = createClient(
    env("SUPABASE_URL"),
    env("SUPABASE_SERVICE_ROLE_KEY"),
    { auth: { persistSession: false } },
  );
  const check = <T>(result: { data: T; error: { message: string } | null }) => {
    if (result.error) throw new Error(`Database: ${result.error.message}`);
    return result.data;
  };

  return {
    async enabledLeagueIds() {
      const rows = check(
        await client.from("leagues").select("id")
          .eq("is_enabled", true).eq("is_reserve", false),
      );
      return (rows ?? []).map((row) => row.id);
    },
    async reserveLeagueIds() {
      const rows = check(
        await client.from("leagues").select("id")
          .eq("is_enabled", true).eq("is_reserve", true)
          .order("sort_order").order("id"),
      );
      return (rows ?? []).map((row) => row.id);
    },
    async offeredReserveIds(from) {
      const rows = check(
        await client.from("fixtures")
          .select("id, leagues!inner(is_enabled, is_reserve)")
          .eq("leagues.is_enabled", true)
          .eq("leagues.is_reserve", true)
          .gte("kickoff_at", from.toISOString()),
      );
      return (rows ?? []).map((row) => row.id);
    },
    async shortDays() {
      const rows = check(await client.rpc("days_to_fill")) ?? [];
      return rows.map((
        row: { starts_at: string; ends_at: string; missing: number },
      ) => ({
        from: new Date(row.starts_at),
        to: new Date(row.ends_at),
        missing: row.missing,
      }));
    },
    async oddsDueLeagueIds() {
      return check(await client.rpc("leagues_due_for_odds")) ?? [];
    },
    async markOddsSynced(leagueIds, now) {
      check(
        await client.from("leagues")
          .update({ odds_synced_at: now.toISOString() })
          .in("id", leagueIds),
      );
    },
    async openFixtureIds(from, to) {
      const rows = check(
        await client.from("fixtures")
          .select("id, leagues!inner(is_enabled)")
          .eq("leagues.is_enabled", true)
          .eq("status", "NS")
          .gte("kickoff_at", from.toISOString())
          .lt("kickoff_at", to.toISOString()),
      );
      return (rows ?? []).map((row) => row.id);
    },
    async awaitingResultIds() {
      return check(await client.rpc("fixtures_awaiting_result")) ?? [];
    },
    async saveFixtures(rows) {
      check(await client.from("fixtures").upsert(rows));
    },
    async saveOdds(rows) {
      check(await client.from("odds").upsert(rows));
    },
    async saveClubs(rows) {
      check(await client.from("clubs").upsert(rows));
    },
    async detailsDue() {
      return check(await client.rpc("claim_details_due")) ?? [];
    },
    async absencesDue() {
      return check(await client.rpc("claim_absences_due")) ?? [];
    },
    async predictionsDue() {
      return check(await client.rpc("claim_predictions_due")) ?? [];
    },
    async tablesDue() {
      return check(await client.rpc("claim_tables_due")) ?? [];
    },
    async previousTablesDue() {
      return check(await client.rpc("claim_previous_tables_due")) ?? [];
    },
    async crestsDue() {
      return check(await client.rpc("claim_crests_due")) ?? [];
    },
    async saveDetails(rows) {
      check(await client.from("fixture_details").upsert(rows));
    },
    async saveAbsences(rows) {
      check(await client.from("fixture_absences").upsert(rows));
    },
    async savePrediction(fixtureId, { home, draw, away }) {
      check(
        await client.rpc("save_prediction", {
          p_fixture_id: fixtureId,
          p_home: home,
          p_draw: draw,
          p_away: away,
        }),
      );
    },
    async saveTable(row) {
      check(await client.from("league_tables").upsert(row));
    },
    async savePreviousTable(row) {
      check(await client.from("previous_league_tables").upsert(row));
    },
    async saveCrest(clubId, image) {
      const hex = Array.from(
        image,
        (byte) => byte.toString(16).padStart(2, "0"),
      ).join("");
      check(
        await client.from("clubs").update({
          crest: `\\x${hex}`,
          crest_synced_at: new Date().toISOString(),
        }).eq("id", clubId),
      );
    },
  };
}

async function sameSecret(given: string, expected: string): Promise<boolean> {
  const digest = async (text: string) =>
    new Uint8Array(
      await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text)),
    );
  const [a, b] = await Promise.all([digest(given), digest(expected)]);
  return a.reduce((diff, byte, i) => diff | (byte ^ b[i]), 0) === 0;
}

function run(task: Task, source: FixtureSource, now: Date) {
  const store = createStore();
  switch (task) {
    case "fixtures":
      return syncFixtures(source, store, now);
    case "results":
      return syncResults(source, store, now);
    case "details":
      return syncDetails(createMatchDataSource(now), store, now);
    case "absences":
      return syncAbsences(createMatchDataSource(now), store, now);
    case "predictions":
      return syncPredictions(createMatchDataSource(now), store);
    case "tables":
      return syncTables(createMatchDataSource(now), store, now);
    case "crests":
      return syncCrests(createMatchDataSource(now), store);
  }
}

Deno.serve(async (request) => {
  if (request.method !== "POST") {
    return Response.json({ error: "method_not_allowed" }, { status: 405 });
  }

  const secret = env("FIXTURES_SYNC_SECRET");
  if (!secret) {
    console.error("FIXTURES_SYNC_SECRET is not set");
    return Response.json({ error: "not_configured" }, { status: 500 });
  }
  if (!await sameSecret(request.headers.get("x-sync-secret") ?? "", secret)) {
    return Response.json({ error: "unauthorized" }, { status: 401 });
  }

  try {
    const { task = "fixtures" } = await request.json().catch(() => ({}));
    if (!TASKS.includes(task)) {
      return Response.json({ error: "unknown_task" }, { status: 400 });
    }
    const now = new Date();
    // Also checks the settings, so it comes first for every task.
    const source = createSource(now);
    if (PAID_TASKS.includes(task) && env("API_FOOTBALL_PLAN") === "free") {
      return Response.json({ skipped: "free_plan" });
    }
    const result = await run(task, source, now);
    if (result.errors.length > 0) {
      console.error(`sync-fixtures (${task}) finished with errors`, result);
      return Response.json(result, { status: 502 });
    }
    console.log(`sync-fixtures (${task}) finished`, result);
    return Response.json(result);
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    console.error("sync-fixtures failed:", message);
    return Response.json({ error: message }, { status: 500 });
  }
});
