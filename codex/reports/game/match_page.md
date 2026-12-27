**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `match_page`
* **Kapcsolódó canvas:** `canvases/game/match_page.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_match_page.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-5br7ml`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* A meccs oldala és a hiányzók, kapcsoló mögött.

### 2.2 Nem-cél (explicit)
* Élő állás, a játékosok egyéni adatai.

## 3) Változások összefoglalója
* **DB:** `fixture_absences`, `get_match()`, a `sync-match-data` a hiányzókat is indítja.
* **Edge Function:** `absences` feladat, az öngól helyének meghatározása.
* **App:** a meccs oldala; a meccskártyák és a szelvény tippjei megnyitják.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* `deno test` és a két meccsadatos SQL-ellenőrzés helyben átment.
* A webes build mintaadattal, böngészőben megnézve.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `fixtures_due_for_absences()`, `match_frame.dart` | Kikapcsolva nincs letöltés, és egyetlen kártya sem nyitja meg a meccs oldalát. | `match_page_checks.sql`, `match_page_test.dart` |
| #2 | PASS | `claim_absences_due()`, `toAbsenceRows()` | A hiányzókat csak esedékes meccsre kéri, és a felépült játékos eltűnik a listából. | `match_page_checks.sql`, `match_data_test.ts` |
| #3 | PASS | `toAbsenceRows()` | A sérülés oka nem kerül az adatbázisba. | `match_data_test.ts` |
| #4 | PASS | `placeOwnGoals()` | Az öngól annál a csapatnál látszik, amelyiknek a gólt számolják. | `match_data_test.ts` |
| #5 | PASS | `get_match()`, `match_sections.dart` | Bekapcsolva vendég is látja az oldalt, és csak az ismert részek látszanak. | `match_page_checks.sql`, `match_page_test.dart`, böngészős próba |

## 8) Advisory notes
* Valódi válasszal a hiányzók listája még nem próbált.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T08:16:49+00:00 → 2026-12-27T08:18:18+00:00 (89s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/match_page.verify.log`
- git: `claude/project-thread-5br7ml@f071d14`
- módosított fájlok (git status): 34

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  49 +++-
 app/lib/l10n/app_hu.arb                            |  49 +++-
 app/lib/l10n/app_localizations.dart                | 246 +++++++++++++++++++++
 app/lib/l10n/app_localizations_en.dart             | 141 ++++++++++++
 app/lib/l10n/app_localizations_hu.dart             | 135 +++++++++++
 app/lib/src/app/router/app_router.dart             |  13 ++
 app/lib/src/features/bets/domain/ticket.dart       |   3 +
 .../bets/presentation/screens/ticket_screen.dart   |   9 +-
 .../presentation/screens/challenge_screen.dart     |   1 +
 .../presentation/widgets/feed_card_view.dart       |   1 +
 .../matches/presentation/widgets/match_card.dart   |  16 +-
 .../matches/presentation/widgets/match_frame.dart  |  99 ++++++---
 .../presentation/screens/team_tips_screen.dart     |   1 +
 app/test/support/fake_tickets_repository.dart      |   1 +
 docs/core_logic/match_data.md                      |  18 +-
 supabase/functions/sync-fixtures/api_football.ts   |   7 +
 supabase/functions/sync-fixtures/index.ts          |  24 +-
 supabase/functions/sync-fixtures/match_data.ts     |  87 +++++++-
 .../functions/sync-fixtures/match_data_sync.ts     |  33 ++-
 .../functions/sync-fixtures/match_data_test.ts     |  73 ++++++
 supabase/functions/sync-fixtures/sample_source.ts  |  50 ++++-
 21 files changed, 995 insertions(+), 61 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/app/router/app_router.dart
 M app/lib/src/features/bets/domain/ticket.dart
 M app/lib/src/features/bets/presentation/screens/ticket_screen.dart
 M app/lib/src/features/challenges/presentation/screens/challenge_screen.dart
 M app/lib/src/features/match_feed/presentation/widgets/feed_card_view.dart
 M app/lib/src/features/matches/presentation/widgets/match_card.dart
 M app/lib/src/features/matches/presentation/widgets/match_frame.dart
 M app/lib/src/features/teams/presentation/screens/team_tips_screen.dart
 M app/test/support/fake_tickets_repository.dart
 M docs/core_logic/match_data.md
 M supabase/functions/sync-fixtures/api_football.ts
 M supabase/functions/sync-fixtures/index.ts
 M supabase/functions/sync-fixtures/match_data.ts
 M supabase/functions/sync-fixtures/match_data_sync.ts
 M supabase/functions/sync-fixtures/match_data_test.ts
 M supabase/functions/sync-fixtures/sample_source.ts
?? app/lib/src/features/matches/data/match_details_repository.dart
?? app/lib/src/features/matches/domain/match_details.dart
?? app/lib/src/features/matches/presentation/screens/match_screen.dart
?? app/lib/src/features/matches/presentation/state/match_details_providers.dart
?? app/lib/src/features/matches/presentation/widgets/match_sections.dart
?? app/test/widget/match_page_test.dart
?? canvases/game/match_page.md
?? codex/codex_checklist/game/match_page.md
?? codex/goals/canvases/game/fill_canvas_match_page.yaml
?? codex/reports/game/match_page.md
?? codex/reports/game/match_page.verify.log
?? supabase/migrations/20261227140000_match_page.sql
?? supabase/sql_checks/match_page_checks.sql
```

<!-- AUTO_VERIFY_END -->
