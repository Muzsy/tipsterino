**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `fixtures_and_odds`
* **Kapcsolódó canvas:** `canvases/matches/fixtures_and_odds.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/matches/fill_canvas_fixtures_and_odds.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/project-thread-a9lti9`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* Meccsek és 1X2 oddsok a saját adatbázisban, ütemezett betöltéssel.
* Meccslista szűrőkkel és tippválasztással, vendégnek is.

### 2.2 Nem-cél (explicit)
* Szelvényképernyő, leadás, elszámolás, távoli adatbázis módosítása.

## 3) Változások összefoglalója
* **DB:** két migráció (`20261225140000`, `20261225140100`), `fixtures_and_odds_checks.sql`.
* **Edge Function:** `supabase/functions/sync-fixtures/`.
* **App:** `matches` feature, a `bets` feature tippjei és sávja, router és alsó menü.
* **CI / scriptek:** `check_functions.sh`, `sync_fixtures.sh`, mindkét workflow.

## 4) Verifikáció
* `./scripts/verify.sh --report codex/reports/matches/fixtures_and_odds.md`: lásd az automatikus blokkot.
* `./scripts/check_functions.sh`: PASS, 7 teszt.
* Helyi PostgreSQL 16 + PostgREST, pótolt `auth`, `vault`, `cron` és `net` sémával: mind a 18 SQL-teszt, az élő meccslista-teszt és az app webes változata PASS.
* Valódi Supabase ellen: a `CI - DB` a `9f22a61` commiton átment. A cron függvénye elindította az Edge Functiont, amely 112 meccset és 102 oddsot mentett, az élő teszt pedig vendégként kiolvasta a listát.
* **Kimaradt:** hívás a valódi API-Football felé, mert nincs kulcs. Kockázat: eltérő válaszforma. Pótlás: első futtatás kulccsal, a függvény naplójának ellenőrzésével.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 Csak a szerver írja és olvassa a táblákat | PASS | `supabase/migrations/20261225140000_fixtures_and_odds.sql:L60-L68` | A kliens szerepköröknek nincs joguk. | SQL-teszt, élő teszt |
| #2 Ütemezett Edge Function, kulcs csak a szerveren | PASS | `supabase/migrations/20261225140100_fixtures_sync_schedule.sql`, `supabase/functions/sync-fixtures/index.ts` | A kulcs a függvény titka, a cím és a jelszó a Vaultban van. | `sync_fixtures.sh` |
| #3 Csak 1X2, kiválasztott bajnokságokkal | PASS | `supabase/functions/sync-fixtures/api_football.ts`, `sync.ts` | Egy piac, egy fogadóiroda, csak bekapcsolt bajnokság. | Deno-tesztek |
| #4 Nap- és bajnokságszűrő, amely megmarad | PASS | `app/lib/src/features/matches/presentation/state/matches_providers.dart` | A szűrő a készüléken tárolódik. | `matches_filter_provider_test.dart`, `matches_screen_test.dart` |
| #5 Saját adatbázis, látható frissítési idő | PASS | `app/lib/src/features/matches/data/matches_repository.dart`, `match_card.dart` | Az app csak a `list_upcoming_fixtures()` függvényt hívja. | élő teszt |
| #6 Egy meccs, egy tipp; elavult és lezárt tiltva | PASS | `app/lib/src/features/bets/presentation/state/bet_slip_provider.dart`, `app/lib/src/features/matches/domain/match.dart` | A tippek meccsenként tárolódnak, a határidők a szerverről jönnek. | `match_test.dart`, `matches_screen_test.dart` |

## 6) Lokalizáció
`matchesTab`, `matches_*`, `bet_slip_*`, magyarul és angolul.

## 8) Advisory notes
* A tippek sávjából a szelvény a 4. szakaszban nyílik meg; addig a sávból csak törölni lehet.
* A függvény csomagverziója a `deno.json` fájlban rögzített, lockfile nélkül, mert a CLI régebbi Deno-t futtathat.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T12:47:29+00:00 → 2026-12-25T12:48:08+00:00 (39s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/matches/fixtures_and_odds.verify.log`
- git: `claude/project-thread-a9lti9@6e5f50f`
- módosított fájlok (git status): 11

**git diff --stat**

```text
 .github/workflows/ci.yml                                | 17 +++++++++++++++++
 .github/workflows/ci_db.yml                             | 13 +++++++++++++
 .../matches/presentation/screens/matches_screen.dart    |  3 ++-
 docs/qa/db_checks.md                                    |  7 +++++--
 4 files changed, 37 insertions(+), 3 deletions(-)
```

**git status --porcelain (preview)**

```text
 M .github/workflows/ci.yml
 M .github/workflows/ci_db.yml
 M app/lib/src/features/matches/presentation/screens/matches_screen.dart
 M docs/qa/db_checks.md
?? canvases/matches/
?? codex/goals/canvases/matches/
?? codex/reports/matches/
?? docs/data_model/fixtures_and_odds_table_doc.md
?? docs/setup/fixtures_sync.md
?? scripts/check_functions.sh
?? scripts/sync_fixtures.sh
```

<!-- AUTO_VERIFY_END -->
