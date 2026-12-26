// Loads the coming week's matches and 1X2 odds, or with {"task": "results"} the
// results that open tickets wait for. Started by the "sync-fixtures" and
// "sync-results" cron jobs; see docs/setup/fixtures_sync.md.

// Named in full: a self-hosted server does not read this function's deno.json.
// deno-lint-ignore no-import-prefix
import { createClient } from "npm:@supabase/supabase-js@2.121.0";

import { ApiFootballSource, type FixtureSource } from "./api_football.ts";
import { FreePlanSource } from "./free_plan_source.ts";
import { SampleSource } from "./sample_source.ts";
import { type FixtureStore, syncFixtures, syncResults } from "./sync.ts";

function env(name: string): string {
  return Deno.env.get(name)?.trim() ?? "";
}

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

function createStore(): FixtureStore {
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
        await client.from("leagues").select("id").eq("is_enabled", true),
      );
      return (rows ?? []).map((row) => row.id);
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
    if (task !== "fixtures" && task !== "results") {
      return Response.json({ error: "unknown_task" }, { status: 400 });
    }
    const now = new Date();
    const sync = task === "results" ? syncResults : syncFixtures;
    const result = await sync(createSource(now), createStore(), now);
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
