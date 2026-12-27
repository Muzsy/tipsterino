**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `badges`
* **Kapcsolódó canvas:** `canvases/game/badges.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_badges.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-5br7ml`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* Készítsd el a jelvényeket egyszeri XP-vel, kapcsoló mögött.

### 2.2 Nem-cél (explicit)
* TippCoin-jutalom, csapatjelvény.

## 3) Változások összefoglalója
* **DB:** `badges`, `user_badges`, `award_badges()` ütemezve, `get_badges()`, új `badge` XP-forrás és `badge_earned` esemény.
* **App:** jelvénykártya a saját és a más profilján, részletek koppintásra, olvasható értesítés.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A jelvények, a feladatok és a napi kérdés SQL-ellenőrzése helyi PostgreSQL 16-on átment.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `award_badges()`, `badgesProvider` | Kikapcsolva nem készül jelvény, és az appban semmi nem látszik. | `badges_checks.sql`, `badges_test.dart` |
| #2 | PASS | `award_badges()`, `user_badges` elsődleges kulcsa | Egy jelvény egyszer jár, egyszeri XP-vel és egy értesítéssel. | `badges_checks.sql` |
| #3 | PASS | `badge_progress()` | A haladás a feladatokkal azonos szabályok szerint számol. | `badges_checks.sql` |
| #4 | PASS | `get_badges()` | Más csak a megszerzett jelvényeket látja, privát profilnál azokat sem. | `badges_checks.sql` |

## 8) Advisory notes
* Bekapcsolás előtt az adatkezelési tájékoztatóba be kell kerülnie, hogy a jelvényeket mások is látják.
* Valódi Supabase-zel és telefonon még nem próbált.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T08:37:59+00:00 → 2026-12-27T08:39:34+00:00 (95s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/badges.verify.log`
- git: `claude/project-thread-5br7ml@d0d6a67`
- módosított fájlok (git status): 23

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  39 +++++-
 app/lib/l10n/app_hu.arb                            |  39 +++++-
 app/lib/l10n/app_localizations.dart                | 156 +++++++++++++++++++++
 app/lib/l10n/app_localizations_en.dart             | 142 +++++++++++++++++++
 app/lib/l10n/app_localizations_hu.dart             | 142 +++++++++++++++++++
 app/lib/src/features/events/domain/user_event.dart |   6 +
 .../presentation/screens/events_inbox_screen.dart  |   5 +
 .../presentation/screens/profile_screen.dart       |   4 +
 .../presentation/screens/user_profile_screen.dart  |   2 +
 app/test/widget/events_inbox_filter_test.dart      |  19 +++
 docs/core_logic/xp_and_tasks.md                    |   2 +-
 docs/data_model/app_settings_table_doc.md          |   1 +
 docs/data_model/user_events_table_doc.md           |   1 +
 13 files changed, 555 insertions(+), 3 deletions(-)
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
 M app/lib/src/features/profile/presentation/screens/profile_screen.dart
 M app/lib/src/features/profile/presentation/screens/user_profile_screen.dart
 M app/test/widget/events_inbox_filter_test.dart
 M docs/core_logic/xp_and_tasks.md
 M docs/data_model/app_settings_table_doc.md
 M docs/data_model/user_events_table_doc.md
?? app/lib/src/features/badges/
?? app/test/widget/badges_test.dart
?? canvases/game/badges.md
?? codex/codex_checklist/game/badges.md
?? codex/goals/canvases/game/fill_canvas_badges.yaml
?? codex/reports/game/badges.md
?? codex/reports/game/badges.verify.log
?? docs/core_logic/badges.md
?? supabase/migrations/20261227160000_badges.sql
?? supabase/sql_checks/badges_checks.sql
```

<!-- AUTO_VERIFY_END -->
