// Generated matches in the API-Football format, for development without a key.
// The pairings and odds are made up; the ids cannot collide with real ones.

import {
  type ApiFixture,
  type ApiOdds,
  BOOKMAKER_ID,
  type FixtureSource,
  MATCH_WINNER_BET_ID,
  type OddsPage,
} from "./api_football.ts";

const HOUR_MS = 60 * 60 * 1000;
const DAY_MS = 24 * HOUR_MS;
const FIRST_ID = 900_000_000;
const KICKOFF_HOURS = [12, 15, 17, 19];

const TEAMS: Record<number, string[]> = {
  271: ["Ferencváros", "Puskás Akadémia", "Paks", "Debrecen", "Győr", "MTK"],
  2: ["Real Madrid", "Bayern München", "Inter", "Arsenal", "PSG", "Benfica"],
  39: ["Liverpool", "Arsenal", "Chelsea", "Everton", "Fulham", "Newcastle"],
  140: ["Barcelona", "Real Madrid", "Sevilla", "Valencia", "Betis", "Getafe"],
  135: ["Inter", "Milan", "Juventus", "Napoli", "Roma", "Lazio"],
  78: ["Bayern München", "Dortmund", "Leipzig", "Leverkusen", "Mainz", "Köln"],
  61: ["PSG", "Marseille", "Lyon", "Monaco", "Lille", "Nice"],
};
const LEAGUE_IDS = Object.keys(TEAMS).map(Number);

interface SampleMatch {
  fixture: ApiFixture;
  odds: ApiOdds | null;
}

export class SampleSource implements FixtureSource {
  constructor(private readonly now: Date) {}

  fixturesOn(date: string): Promise<ApiFixture[]> {
    const day = Date.parse(date) / DAY_MS;
    return Promise.resolve(this.matchesOn(day).map((match) => match.fixture));
  }

  fixturesById(ids: number[]): Promise<ApiFixture[]> {
    const days = new Set(ids.map((id) => Math.floor((id - FIRST_ID) / 100)));
    return Promise.resolve(
      [...days].flatMap((day) => this.matchesOn(day))
        .map((match) => match.fixture)
        .filter((fixture) => ids.includes(fixture.fixture.id)),
    );
  }

  odds(leagueId: number, _season: number, _page: number): Promise<OddsPage> {
    const today = Math.floor(this.now.getTime() / DAY_MS);
    const items = Array.from({ length: 8 }, (_, i) => this.matchesOn(today + i))
      .flat()
      .filter((match) => match.fixture.league.id === leagueId)
      .flatMap((match) => match.odds ?? []);
    return Promise.resolve({ items, totalPages: 1 });
  }

  /** The same day always gives the same matches, so repeated syncs update them. */
  private matchesOn(day: number): SampleMatch[] {
    return LEAGUE_IDS.flatMap((leagueId, leagueIndex) =>
      [0, 1].map((slot) =>
        this.match(day, leagueId, leagueIndex * 2 + slot, slot)
      )
    );
  }

  /** Some matches end unusually, so every way of settling can be tried. */
  private status(kickoff: number, seed: number): string {
    const elapsed = this.now.getTime() - kickoff;
    if (elapsed < 0) return "NS";
    if (seed % 10 === 1) return "PST";
    if (seed % 10 === 2) return "CANC";
    if (elapsed < 2 * HOUR_MS) return "2H";
    return seed % 10 === 3 ? "AET" : "FT";
  }

  private match(
    day: number,
    leagueId: number,
    number: number,
    slot: number,
  ): SampleMatch {
    const id = FIRST_ID + day * 100 + number;
    const seed = day * 7 + number * 3;
    const teams = TEAMS[leagueId];
    const kickoff = day * DAY_MS +
      KICKOFF_HOURS[seed % KICKOFF_HOURS.length] * HOUR_MS;
    // The two matches of a league use different halves of its teams.
    const home = teams[slot * 3 + day % 3];
    const away = teams[slot * 3 + (day + 1) % 3];

    const status = this.status(kickoff, seed);
    const isOver = status === "FT" || status === "AET";
    // A match reaches extra time only from a draw.
    const homeGoals = seed % 4;
    const awayGoals = status === "AET" ? homeGoals : seed % 3;
    const fixture: ApiFixture = {
      fixture: {
        id,
        date: new Date(kickoff).toISOString(),
        status: { short: status },
      },
      score: {
        fulltime: {
          home: isOver ? homeGoals : null,
          away: isOver ? awayGoals : null,
        },
      },
      league: { id: leagueId, season: 2026 },
      teams: { home: { name: home }, away: { name: away } },
    };

    // Every 9th match has no odds, every 11th has odds the source stopped
    // refreshing, so both cases show up in the app.
    if (seed % 9 === 0) return { fixture, odds: null };
    const age = seed % 11 === 0 ? 12 * HOUR_MS : HOUR_MS;
    return {
      fixture,
      odds: {
        fixture: { id },
        update: new Date(this.now.getTime() - age).toISOString(),
        bookmakers: [{
          id: BOOKMAKER_ID,
          bets: [{
            id: MATCH_WINNER_BET_ID,
            values: [
              { value: "Home", odd: (1.4 + (seed % 13) * 0.15).toFixed(2) },
              { value: "Draw", odd: (3.1 + (seed % 5) * 0.2).toFixed(2) },
              { value: "Away", odd: (1.9 + (seed % 17) * 0.2).toFixed(2) },
            ],
          }],
        }],
      },
    };
  }
}
