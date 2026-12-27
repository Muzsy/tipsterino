**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `machine`
* **Kapcsolódó canvas:** `canvases/game/machine.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_machine.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-5br7ml`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* Készítsd el a heti játékot az API-Football előrejelzése ellen, kapcsoló mögött.

### 2.2 Nem-cél (explicit)
* TippCoin-tét, ranglista.

## 3) Változások összefoglalója
* **DB:** heti forduló, tippek, lezárás, XP és esemény; közös `week_fixtures()` a csapatmeccsel.
* **Edge Function:** `predictions` feladat a `sync-fixtures` függvényben.
* **App:** kártya a kezdőlapon, tippelő és eredményképernyő, olvasható értesítés; a kihívás tippsora közös widget lett.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A gép elleni játék, a csapatmeccs, a kihívás és a jelvények SQL-ellenőrzése helyi PostgreSQL 16-on átment.
* A 26 Deno-teszt átment.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `open_machine_round()`, `machineRoundProvider` | Kikapcsolva nem indul forduló, és az appban semmi nem látszik. | `machine_checks.sql`, `machine_test.dart` |
| #2 | PASS | `open_machine_round()` | Hetente egy forduló indul, rögzített oddsokkal. | `machine_checks.sql` |
| #3 | PASS | `get_machine_round()`, `save_prediction()` | A gép tippje csak a kezdés után látszik, és a zárás után nem változik. | `machine_checks.sql` |
| #4 | PASS | `settle_machine_rounds()` | A forduló egyszer zárul le, a győztes egyszer kap XP-t. | `machine_checks.sql` |
| #5 | PASS | `machine_outcome()` | Előrejelzés nélkül is van ellenfél. | `machine_checks.sql` |

## 8) Advisory notes
* Bekapcsolás előtt az adatkezelési tájékoztatót bővíteni kell.
* Az előrejelzés letöltése valódi API-válasszal ezzel a kóddal még nem futott, csak mintaadattal.
* Valódi Supabase-zel és telefonon még nem próbált.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T08:45:58+00:00 → 2026-12-27T08:47:33+00:00 (95s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/machine.verify.log`
- git: `claude/project-thread-5br7ml@9740f5f`
- módosított fájlok (git status): 31

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            | 17 ++++-
 app/lib/l10n/app_hu.arb                            | 17 ++++-
 app/lib/l10n/app_localizations.dart                | 72 ++++++++++++++++++++++
 app/lib/l10n/app_localizations_en.dart             | 51 +++++++++++++++
 app/lib/l10n/app_localizations_hu.dart             | 51 +++++++++++++++
 app/lib/src/app/router/app_router.dart             |  7 +++
 .../presentation/screens/challenge_screen.dart     | 39 +-----------
 app/lib/src/features/events/domain/user_event.dart |  3 +
 .../presentation/screens/events_inbox_screen.dart  |  5 ++
 .../home/presentation/screens/home_screen.dart     |  4 ++
 app/test/widget/events_inbox_filter_test.dart      | 19 ++++++
 docs/core_logic/xp_and_tasks.md                    |  2 +-
 docs/data_model/app_settings_table_doc.md          |  2 +
 docs/data_model/user_events_table_doc.md           |  1 +
 supabase/functions/sync-fixtures/api_football.ts   |  9 +++
 supabase/functions/sync-fixtures/index.ts          | 19 +++++-
 supabase/functions/sync-fixtures/match_data.ts     | 30 +++++++++
 .../functions/sync-fixtures/match_data_sync.ts     | 16 +++++
 .../functions/sync-fixtures/match_data_test.ts     | 32 ++++++++++
 supabase/functions/sync-fixtures/sample_source.ts  | 10 +++
 20 files changed, 366 insertions(+), 40 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/app/router/app_router.dart
 M app/lib/src/features/challenges/presentation/screens/challenge_screen.dart
 M app/lib/src/features/events/domain/user_event.dart
 M app/lib/src/features/events/presentation/screens/events_inbox_screen.dart
 M app/lib/src/features/home/presentation/screens/home_screen.dart
 M app/test/widget/events_inbox_filter_test.dart
 M docs/core_logic/xp_and_tasks.md
 M docs/data_model/app_settings_table_doc.md
 M docs/data_model/user_events_table_doc.md
 M supabase/functions/sync-fixtures/api_football.ts
 M supabase/functions/sync-fixtures/index.ts
 M supabase/functions/sync-fixtures/match_data.ts
 M supabase/functions/sync-fixtures/match_data_sync.ts
 M supabase/functions/sync-fixtures/match_data_test.ts
 M supabase/functions/sync-fixtures/sample_source.ts
?? app/lib/src/features/challenges/presentation/widgets/challenge_tip_row.dart
?? app/lib/src/features/machine/
?? app/test/widget/machine_test.dart
?? canvases/game/machine.md
?? codex/codex_checklist/game/machine.md
?? codex/goals/canvases/game/fill_canvas_machine.yaml
?? codex/reports/game/machine.md
?? codex/reports/game/machine.verify.log
?? docs/core_logic/machine.md
?? supabase/migrations/20261227170000_machine.sql
?? supabase/sql_checks/machine_checks.sql
```

<!-- AUTO_VERIFY_END -->
