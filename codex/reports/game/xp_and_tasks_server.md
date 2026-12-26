**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `xp_and_tasks_server`
* **Kapcsolódó canvas:** `canvases/game/xp_and_tasks_server.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_xp_and_tasks_server.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/jatek-feladatok`
* **Fókusz terület:** DB | Mixed

## 2) Scope
### 2.1 Cél
* Az XP, a szintek és a feladatok szerveroldala, valamint a teljesítés szövege az Eseményekben.

### 2.2 Nem-cél (explicit)
* Feladatkártya és szint a képernyőn, avatar vagy keret feloldása, jelvények, csapatfeladat.

## 3) Változások összefoglalója
* **DB:** `xp_ledger`, `tasks`, `task_rounds`, tíz induló feladat, `get_tasks`, két ütemezett feladat, `level` a `get_profile` válaszában.
* **App:** a `task_completed` esemény szövege.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az összes SQL-teszt helyi PostgreSQL 16 ellen, pótolt Supabase-sémákkal: PASS. Valódi Supabase ellen a `CI - DB` futtatja.

## 5) DoD → Evidence Matrix
Migráció: `supabase/migrations/20261226220000_xp_and_tasks.sql`. SQL-teszt: `supabase/sql_checks/xp_and_tasks_checks.sql`.

| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 Az app nem írhat XP-t | PASS | `xp_ledger` | Kizárólag szerverfüggvény ír, trigger tiltja a módosítást. | SQL-teszt |
| #2 Egyszeri jóváírás | PASS | `award_tasks` | Egyedi hivatkozás, értesítés csak új sorhoz. | SQL-teszt |
| #3 Közös, váltakozó feladatok | PASS | `open_task_rounds` | A legrégebben kiírt következik. | SQL-teszt |
| #4 Nincs ösztönzés túlzott játékra | PASS | `task_progress` | A mérőszámok között nincs ilyen. | SQL-teszt |
| #5 Késő eredmény | PASS | `task_progress` | A leadáskori kezdés dönt. | SQL-teszt |
| #6 Láthatóság, szöveg | PASS | `get_profile` | Privát profilnál `null`. | SQL-teszt, `events_inbox_filter_test.dart` |

## 8) Advisory notes
* A feladatok, az XP-értékek és a szintlépés kiinduló javaslatok, a táblákban módosíthatók.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T19:08:51+00:00 → 2026-12-26T19:09:47+00:00 (56s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/xp_and_tasks_server.verify.log`
- git: `claude/jatek-feladatok@f273385`
- módosított fájlok (git status): 20

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                               |  8 ++++++++
 app/lib/l10n/app_hu.arb                               |  8 ++++++++
 app/lib/l10n/app_localizations.dart                   | 12 ++++++++++++
 app/lib/l10n/app_localizations_en.dart                |  8 ++++++++
 app/lib/l10n/app_localizations_hu.dart                |  8 ++++++++
 app/lib/src/features/events/domain/user_event.dart    |  7 +++++++
 .../presentation/screens/events_inbox_screen.dart     |  7 +++++++
 app/test/widget/events_inbox_filter_test.dart         | 19 +++++++++++++++++++
 docs/data_model/app_settings_table_doc.md             |  2 ++
 docs/data_model/profile_stats_doc.md                  |  2 +-
 docs/data_model/user_events_table_doc.md              |  1 +
 docs/qa/db_checks.md                                  |  3 +++
 12 files changed, 84 insertions(+), 1 deletion(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/features/events/domain/user_event.dart
 M app/lib/src/features/events/presentation/screens/events_inbox_screen.dart
 M app/test/widget/events_inbox_filter_test.dart
 M docs/data_model/app_settings_table_doc.md
 M docs/data_model/profile_stats_doc.md
 M docs/data_model/user_events_table_doc.md
 M docs/qa/db_checks.md
?? canvases/game/xp_and_tasks_server.md
?? codex/codex_checklist/game/xp_and_tasks_server.md
?? codex/goals/canvases/game/fill_canvas_xp_and_tasks_server.yaml
?? codex/reports/game/xp_and_tasks_server.md
?? codex/reports/game/xp_and_tasks_server.verify.log
?? docs/core_logic/xp_and_tasks.md
?? supabase/migrations/20261226220000_xp_and_tasks.sql
?? supabase/sql_checks/xp_and_tasks_checks.sql
```

<!-- AUTO_VERIFY_END -->
