**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `daily_question`
* **Kapcsolódó canvas:** `canvases/game/daily_question.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_daily_question.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-5br7ml`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* Készítsd el a napi kérdést és az új heti feladatokat, kapcsoló mögött.

### 2.2 Nem-cél (explicit)
* Jelvények, tét, értesítés.

## 3) Változások összefoglalója
* **DB:** `daily_questions`, `daily_question_answers`, kérdés készítése és lezárása ütemezve, négy új heti feladat, `tasks.min_goals`, `is_comeback`, `requires_setting`.
* **App:** napi kérdés kártyája a kezdőlapon.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A napi kérdés, a feladatok, a kihívás és a meccslap SQL-ellenőrzése helyi PostgreSQL 16-on átment.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `open_daily_question()`, `tasks.requires_setting` | Kikapcsolva nincs kérdés, és a feladatai sem kerülnek sorra. | `daily_question_checks.sql`, `daily_question_test.dart` |
| #2 | PASS | `open_daily_question()`, `daily_question_result()` | Naponta legfeljebb egy kérdés készül, és csak olyan, amelyre a meccs választ ad. | `daily_question_checks.sql` |
| #3 | PASS | `answer_daily_question()`, `settle_daily_questions()` | A kezdés után nem lehet válaszolni, a helyes válasz egyszer ér XP-t. | `daily_question_checks.sql` |
| #4 | PASS | `daily_question_streak()`, `get_daily_question()` | A sorozatot csak hibás válasz szakítja meg, és a privát profilé nem látszik. | `daily_question_checks.sql` |
| #5 | PASS | `task_progress()` | Az új feladatok csak a feltételnek megfelelő meccset számolják. | `daily_question_checks.sql` |

## 8) Advisory notes
* Bekapcsolás előtt az adatkezelési tájékoztatóba be kell kerülnie a válaszok tárolásának és a sorozat láthatóságának.
* Valódi Supabase-zel és telefonon még nem próbált.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T08:32:12+00:00 → 2026-12-27T08:33:44+00:00 (92s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/daily_question.verify.log`
- git: `claude/project-thread-5br7ml@9b8fda3`
- módosított fájlok (git status): 18

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  33 ++++-
 app/lib/l10n/app_hu.arb                            |  33 ++++-
 app/lib/l10n/app_localizations.dart                | 144 +++++++++++++++++++++
 app/lib/l10n/app_localizations_en.dart             |  92 +++++++++++++
 app/lib/l10n/app_localizations_hu.dart             |  92 +++++++++++++
 .../home/presentation/screens/home_screen.dart     |   4 +
 docs/core_logic/xp_and_tasks.md                    |   7 +-
 docs/data_model/app_settings_table_doc.md          |   1 +
 8 files changed, 402 insertions(+), 4 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/features/home/presentation/screens/home_screen.dart
 M docs/core_logic/xp_and_tasks.md
 M docs/data_model/app_settings_table_doc.md
?? app/lib/src/features/daily_question/
?? app/test/widget/daily_question_test.dart
?? canvases/game/daily_question.md
?? codex/codex_checklist/game/daily_question.md
?? codex/goals/canvases/game/fill_canvas_daily_question.yaml
?? codex/reports/game/daily_question.md
?? codex/reports/game/daily_question.verify.log
?? docs/core_logic/daily_question.md
?? supabase/migrations/20261227150000_daily_question.sql
?? supabase/sql_checks/daily_question_checks.sql
```

<!-- AUTO_VERIFY_END -->
