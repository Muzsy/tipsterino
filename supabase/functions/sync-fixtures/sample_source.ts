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

import type {
  ApiAbsence,
  ApiFixtureDetails,
  ApiPrediction,
  ApiScorer,
  ApiStandings,
  MatchDataSource,
} from "./match_data.ts";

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
/** The same club has the same id in every league. */
const CLUBS = [...new Set(Object.values(TEAMS).flat())];
const clubId = (name: string) => FIRST_ID + CLUBS.indexOf(name);
const club = (name: string) => ({ id: clubId(name), name });
/** One grey pixel. */
const CREST = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAAAAAA6fptVAAAACklEQVR4nGNo" +
  "AAAAggCBd81ytgAAAABJRU5ErkJggg==";
const LEAGUE_IDS = Object.keys(TEAMS).map(Number);

interface Club {
  id: number;
  name: string;
}

interface SampleMatch {
  fixture: ApiFixture;
  odds: ApiOdds | null;
}

export class SampleSource implements FixtureSource, MatchDataSource {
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

  async detailedFixtures(ids: number[]): Promise<ApiFixtureDetails[]> {
    return (await this.fixturesById(ids)).map((item) => {
      const { home, away } = item.teams as { home: Club; away: Club };
      const { home: homeGoals, away: awayGoals } = item.score.fulltime;
      const hasLineups = item.fixture.status.short !== "PST" &&
        Date.parse(item.fixture.date) - this.now.getTime() < HOUR_MS;
      const player = (team: Club, number: number) => ({
        id: team.id * 10 + number,
        name: `${team.name} ${number}`,
      });
      const goals = (team: Club, count: number | null) =>
        Array.from({ length: count ?? 0 }, (_, i) => ({
          time: { elapsed: 12 + i * 20, extra: null },
          team,
          player: player(team, 9),
          assist: player(team, 10),
          type: "Goal",
          detail: "Normal Goal",
        }));
      const isOver = homeGoals !== null;
      return {
        ...item,
        fixture: {
          ...item.fixture,
          referee: "Minta Játékvezető",
          venue: { name: `${home.name} Stadion`, city: "Mintaváros" },
        },
        league: { ...item.league, round: "Regular Season - 1" },
        goals: item.score.fulltime,
        events: isOver
          ? [
            ...goals(home, homeGoals),
            ...goals(away, awayGoals),
            {
              time: { elapsed: 45, extra: 2 },
              team: home,
              player: player(home, 4),
              assist: { id: null, name: null },
              type: "Card",
              detail: "Yellow Card",
            },
            {
              time: { elapsed: 70, extra: null },
              team: away,
              player: player(away, 11),
              assist: player(away, 14),
              type: "subst",
              detail: "Substitution 1",
            },
          ].sort((a, b) => a.time.elapsed - b.time.elapsed)
          : [],
        lineups: hasLineups
          ? [home, away].map((team) => ({
            team,
            formation: "4-3-3",
            coach: { name: `${team.name} edző` },
            startXI: Array.from({ length: 11 }, (_, i) => ({
              player: { ...player(team, i + 1), number: i + 1 },
            })),
            substitutes: [12, 14].map((number) => ({
              player: { ...player(team, number), number },
            })),
          }))
          : [],
        statistics: isOver
          ? [home, away].map((team) => ({
            team,
            statistics: [
              { type: "Shots on Goal", value: 5 },
              { type: "Ball Possession", value: "50%" },
              { type: "expected_goals", value: "1.20" },
            ],
          }))
          : [],
      };
    });
  }

  async absences(ids: number[]): Promise<ApiAbsence[]> {
    return (await this.fixturesById(ids)).flatMap(({ fixture, teams }) => {
      const { home, away } = teams as { home: Club; away: Club };
      const absence = (team: Club, number: number, type: string) => ({
        player: {
          id: team.id * 10 + number,
          name: `${team.name} ${number}`,
          type,
          reason: number === 7 ? "Suspended" : "Injury",
        },
        team,
        fixture,
      });
      return [
        absence(home, 7, "Missing Fixture"),
        absence(home, 8, "Questionable"),
        absence(away, 6, "Missing Fixture"),
      ];
    });
  }

  predictions(fixtureId: number): Promise<ApiPrediction[]> {
    const percent = [
      { home: "45%", draw: "45%", away: "10%" },
      { home: "20%", draw: "30%", away: "50%" },
      { home: "60%", draw: "25%", away: "15%" },
    ][fixtureId % 3];
    return Promise.resolve([{ predictions: { percent } }]);
  }

  standings(leagueId: number, _season: number): Promise<ApiStandings[]> {
    const teams = TEAMS[leagueId] ?? [];
    return Promise.resolve([{
      league: {
        standings: [teams.map((name, i) => ({
          rank: i + 1,
          team: club(name),
          points: 40 - i * 5,
          form: "WDLWW",
          description: i === 0
            ? "Promotion - Champions League"
            : i === teams.length - 1
            ? "Relegation"
            : null,
          all: {
            played: 18,
            win: 12 - i,
            draw: 4,
            lose: 2 + i,
            goals: { for: 35 - i * 3, against: 15 + i * 2 },
          },
          home: {
            played: 9,
            win: 7 - i,
            draw: 1,
            lose: 1 + i,
            goals: { for: 20 - i * 2, against: 7 + i },
          },
          away: {
            played: 9,
            win: 5,
            draw: 3,
            lose: 1,
            goals: { for: 15 - i, against: 8 + i },
          },
        }))],
      },
    }]);
  }

  scorers(leagueId: number, _season: number): Promise<ApiScorer[]> {
    return Promise.resolve(
      (TEAMS[leagueId] ?? []).map((name, i) => ({
        player: { id: clubId(name) * 10 + 9, name: `${name} 9` },
        statistics: [{
          team: club(name),
          games: { appearences: 18 },
          goals: { total: 14 - i * 2, assists: i },
          penalty: { scored: i % 2 },
        }],
      })),
    );
  }

  crest(_clubId: number): Promise<Uint8Array> {
    return Promise.resolve(
      Uint8Array.from(atob(CREST), (char) => char.charCodeAt(0)),
    );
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
      teams: { home: club(home), away: club(away) },
    };

    // Every 9th match has no odds, every 11th has odds that have not
    // changed for days, which is usual and must not stop the betting.
    if (seed % 9 === 0) return { fixture, odds: null };
    const age = seed % 11 === 0 ? 5 * DAY_MS : HOUR_MS;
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
