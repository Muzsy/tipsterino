**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `challenges_server`
* **Kapcsolódó canvas:** `canvases/game/challenges_server.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_challenges_server.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/jatek-kihivas`
* **Fókusz terület:** DB | Mixed

## 2) Scope
### 2.1 Cél
* A kihívás szerveroldala, valamint az értesítések szövege az Eseményekben.

### 2.2 Nem-cél (explicit)
* Képernyők, csapatkihívás, nyilvános kihívás.

## 3) Változások összefoglalója
* **DB:** négy tábla, `create_challenge`, `submit_challenge_tips`, `decline_challenge`, `get_challenge`, `list_challenges`, `settle_challenges`, új heti feladat.
* **Teljes út:** a `check_settlement.sh` négy kihívást is végigvisz.
* **App:** a `challenge` események szövege.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az összes SQL-teszt helyi PostgreSQL 16 ellen, pótolt Supabase-sémákkal: PASS. Valódi Supabase ellen a `CI - DB` futtatja.

## 5) DoD → Evidence Matrix
Migráció: `supabase/migrations/20261226230000_challenges.sql`. SQL-teszt: `supabase/sql_checks/challenges_checks.sql`.

| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 Rejtett tippek | PASS | `challenge_to_json` | Egyetlen kiadási pont, a táblák zártak. | SQL-teszt |
| #2 Magától lezárul | PASS | `settle_challenges` | Az ütemezett paranccsal, mintaadaton is. | SQL-teszt, `check_settlement.sh` |
| #3 Pontozás | PASS | `challenge_points` | Rögzített oddsból számol. | SQL-teszt |
| #4 Zárás, lejárat | PASS | `challenge_closes_at` | Elhalasztás nem nyitja újra. | SQL-teszt |
| #5 Tiltás, fióktörlés | PASS | `delete_open_challenges_of_blocked` | Az értesítések is törlődnek. | SQL-teszt |
| #6 Szelvények változatlanok | PASS | `match_result` | A meglévő ellenőrzések módosítás nélkül futnak. | `ticket_settlement_checks.sql` |

## 8) Advisory notes
* Kiinduló javaslatok, szerveren módosíthatók: napi 5 kihívás, 30 XP a győzelemért.
* A `check_settlement.sh` helyben nem futott, a `CI - DB` futtatja.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T19:15:20+00:00 → 2026-12-26T19:16:10+00:00 (50s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/challenges_server.verify.log`
- git: `claude/jatek-kihivas@6e2fb06`
- módosított fájlok (git status): 21

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  8 ++++
 app/lib/l10n/app_hu.arb                            |  8 ++++
 app/lib/l10n/app_localizations.dart                | 12 +++++
 app/lib/l10n/app_localizations_en.dart             | 21 +++++++++
 app/lib/l10n/app_localizations_hu.dart             | 21 +++++++++
 .../presentation/screens/events_inbox_screen.dart  |  6 +++
 app/test/widget/events_inbox_filter_test.dart      | 19 ++++++++
 docs/core_logic/ticket_settlement.md               |  3 ++
 docs/core_logic/xp_and_tasks.md                    |  1 +
 docs/data_model/app_settings_table_doc.md          |  3 ++
 docs/data_model/user_events_table_doc.md           |  2 +-
 docs/qa/db_checks.md                               |  4 ++
 scripts/check_settlement.sh                        | 52 +++++++++++++++++++---
 13 files changed, 154 insertions(+), 6 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/features/events/presentation/screens/events_inbox_screen.dart
 M app/test/widget/events_inbox_filter_test.dart
 M docs/core_logic/ticket_settlement.md
 M docs/core_logic/xp_and_tasks.md
 M docs/data_model/app_settings_table_doc.md
 M docs/data_model/user_events_table_doc.md
 M docs/qa/db_checks.md
 M scripts/check_settlement.sh
?? canvases/game/challenges_server.md
?? codex/codex_checklist/game/challenges_server.md
?? codex/goals/canvases/game/fill_canvas_challenges_server.yaml
?? codex/reports/game/challenges_server.md
?? codex/reports/game/challenges_server.verify.log
?? docs/core_logic/challenges.md
?? supabase/migrations/20261226230000_challenges.sql
?? supabase/sql_checks/challenges_checks.sql
```

<!-- AUTO_VERIFY_END -->
