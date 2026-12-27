**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `match_questions`
* **Kapcsolódó canvas:** `canvases/game/match_questions.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_match_questions.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-5br7ml`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* Tegyél fel kérdéseket a kihívás és a csapatmeccs meccseiről, kapcsoló mögött.

### 2.2 Nem-cél (explicit)
* Gólszerzős kérdés, külön jutalom, TippCoin-tét.

## 3) Változások összefoglalója
* **DB:** sorsolt kérdések, válaszok, lezárás; a kihívás és a csapatmeccs pontszáma a kérdésekét is tartalmazza.
* **App:** kérdéskártyák a kihívás és a csapatmeccs tippjei alatt; a válaszgombok közösek a napi kérdéssel.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A meccskérdések, a kihívás, a csapatmeccs, a napi kérdés, a gép elleni játék és a jelvények SQL-ellenőrzése helyi PostgreSQL 16-on átment.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `add_match_questions()`, `MatchQuestionsSection` | Kikapcsolva nem készül kérdés, és az appban semmi nem látszik. | `match_questions_checks.sql`, a meglévő képernyőtesztek kérdés nélkül |
| #2 | PASS | `add_match_questions()` | Bekapcsolva az új kihívás és forduló különböző meccsekről kap kérdéseket. | `match_questions_checks.sql` |
| #3 | PASS | `answer_match_question()`, `match_question_to_json()` | A válasz a zárásig módosítható, a baráté csak a kezdés után látszik. | `match_questions_checks.sql`, `challenges_test.dart` |
| #4 | PASS | `settle_match_questions()`, `challenge_points()` | A helyes válasz egyszer ad pontot, az érvénytelen kérdés nem ad. | `match_questions_checks.sql` |

## 8) Advisory notes
* Bekapcsolás előtt az adatkezelési tájékoztatót bővíteni kell.
* Valódi Supabase-zel és telefonon még nem próbált.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T08:53:56+00:00 → 2026-12-27T08:55:38+00:00 (102s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/match_questions.verify.log`
- git: `claude/project-thread-5br7ml@50d49a5`
- módosított fájlok (git status): 28

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  8 +-
 app/lib/l10n/app_hu.arb                            |  8 +-
 app/lib/l10n/app_localizations.dart                | 24 ++++++
 app/lib/l10n/app_localizations_en.dart             | 16 ++++
 app/lib/l10n/app_localizations_hu.dart             | 16 ++++
 .../src/features/challenges/domain/challenge.dart  |  4 +
 .../presentation/screens/challenge_screen.dart     | 10 +++
 .../daily_question/domain/daily_question.dart      |  8 +-
 .../presentation/widgets/daily_question_block.dart | 96 ++++------------------
 app/lib/src/features/teams/domain/team_match.dart  |  4 +
 .../presentation/screens/team_tips_screen.dart     |  8 ++
 app/test/support/fake_challenges_repository.dart   |  2 +
 app/test/support/fake_teams_repository.dart        |  2 +
 app/test/widget/challenges_test.dart               | 90 ++++++++++++++++++++
 app/test/widget/teams_test.dart                    | 15 ++++
 docs/core_logic/challenges.md                      |  2 +-
 docs/core_logic/teams.md                           |  1 +
 17 files changed, 226 insertions(+), 88 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/features/challenges/domain/challenge.dart
 M app/lib/src/features/challenges/presentation/screens/challenge_screen.dart
 M app/lib/src/features/daily_question/domain/daily_question.dart
 M app/lib/src/features/daily_question/presentation/widgets/daily_question_block.dart
 M app/lib/src/features/teams/domain/team_match.dart
 M app/lib/src/features/teams/presentation/screens/team_tips_screen.dart
 M app/test/support/fake_challenges_repository.dart
 M app/test/support/fake_teams_repository.dart
 M app/test/widget/challenges_test.dart
 M app/test/widget/teams_test.dart
 M docs/core_logic/challenges.md
 M docs/core_logic/teams.md
?? app/lib/src/features/daily_question/presentation/widgets/answer_buttons.dart
?? app/lib/src/features/match_questions/
?? app/test/support/fake_match_questions_repository.dart
?? canvases/game/match_questions.md
?? codex/codex_checklist/game/match_questions.md
?? codex/goals/canvases/game/fill_canvas_match_questions.yaml
?? codex/reports/game/match_questions.md
?? codex/reports/game/match_questions.verify.log
?? docs/core_logic/match_questions.md
?? supabase/migrations/20261227180000_match_questions.sql
?? supabase/sql_checks/match_questions_checks.sql
```

<!-- AUTO_VERIFY_END -->
