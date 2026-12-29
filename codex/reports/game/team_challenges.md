**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `team_challenges`
* **Kapcsolódó canvas:** `canvases/game/team_challenges.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_team_challenges.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-sxq19o`
* **Fókusz terület:** App és Supabase

## 2) Scope
### 2.1 Cél
* Egy csapat listából választhatja ki, kivel játssza a következő heti csapatmeccset.

### 2.2 Nem-cél (explicit)
* Második heti csapatmeccs, név szerinti keresés, bezárt oldalas értesítés, jogi szövegek (külön PR, Ákos jóváhagyása után).

## 3) Változások összefoglalója
* **Szerver:** `20261229233000_team_challenges.sql`, kapcsoló alapból 0.
* **App:** `/team/opponents`, a kapott kihívás kártyája, a következő ellenfél a csapat oldalán, hírek a chatben és a harang alatt.
* **Címer:** az alap címer kártyán is látszik (`TeamCrest.isOnCard`).

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az új SQL-ellenőrzés helyi PostgreSQL 16-on átmegy.
* A képernyőket mind a hat kinézetben megnéztük.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `list_challengeable_teams()`, `stranger_team_to_json()` | A listán csak a kihívható csapatok vannak, tagok nélkül. | `team_challenges_checks.sql` |
| #2 | PASS | `agree_on_team_match()`, `pair_teams()` | Egy csapatnak egy elfogadott ellenfele lehet, és a forduló őket párosítja. | `team_challenges_checks.sql` |
| #3 | PASS | `TeamOpponentsScreen`, `TeamChallengeCard`, `TeamScreen` | A tag kihívhat, válaszolhat, és látja a következő ellenfelet. | `teams_test.dart` |
| #4 | PASS | `team_challenge_caller()`, `teamChallengesEnabledProvider` | Kikapcsolva semmi nem látszik és nem működik. | `team_challenges_checks.sql`, `teams_test.dart` |

## 8) Advisory notes
* Valódi Supabase-zel még nem próbált. Bekapcsolni csak az új jogi szöveg kiadása után szabad.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-29T19:15:45+00:00 → 2026-12-29T19:18:52+00:00 (187s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/team_challenges.verify.log`
- git: `claude/project-thread-sxq19o@ac5daac`
- módosított fájlok (git status): 29

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  43 +++++-
 app/lib/l10n/app_hu.arb                            |  43 +++++-
 app/lib/l10n/app_localizations.dart                | 172 ++++++++++++++++++++-
 app/lib/l10n/app_localizations_en.dart             | 127 ++++++++++++++-
 app/lib/l10n/app_localizations_hu.dart             | 125 ++++++++++++++-
 app/lib/src/app/router/app_router.dart             |   7 +
 .../presentation/screens/events_inbox_screen.dart  |   3 +-
 .../presentation/widgets/notice_host.dart          |  10 +-
 .../shop/presentation/widgets/team_crest.dart      |  18 ++-
 .../src/features/teams/data/teams_repository.dart  |  41 +++++
 .../src/features/teams/domain/team_message.dart    |  35 +++++
 .../teams/presentation/screens/team_screen.dart    |  52 ++++++-
 .../teams/presentation/state/teams_providers.dart  |  31 +++-
 .../features/teams/presentation/team_labels.dart   |  44 ++++++
 app/test/support/fake_teams_repository.dart        |  81 ++++++++++
 app/test/widget/notices_test.dart                  |   2 +-
 app/test/widget/teams_test.dart                    |  90 ++++++++++-
 docs/core_logic/teams.md                           |  25 ++-
 docs/qa/db_checks.md                               |   2 +
 19 files changed, 926 insertions(+), 25 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/app/router/app_router.dart
 M app/lib/src/features/events/presentation/screens/events_inbox_screen.dart
 M app/lib/src/features/notifications/presentation/widgets/notice_host.dart
 M app/lib/src/features/shop/presentation/widgets/team_crest.dart
 M app/lib/src/features/teams/data/teams_repository.dart
 M app/lib/src/features/teams/domain/team_message.dart
 M app/lib/src/features/teams/presentation/screens/team_screen.dart
 M app/lib/src/features/teams/presentation/state/teams_providers.dart
 M app/lib/src/features/teams/presentation/team_labels.dart
 M app/test/support/fake_teams_repository.dart
 M app/test/widget/notices_test.dart
 M app/test/widget/teams_test.dart
 M docs/core_logic/teams.md
 M docs/qa/db_checks.md
?? app/lib/src/features/teams/domain/team_challenge.dart
?? app/lib/src/features/teams/presentation/screens/team_opponents_screen.dart
?? app/lib/src/features/teams/presentation/widgets/team_challenge_answer.dart
?? canvases/game/team_challenges.md
?? codex/codex_checklist/game/team_challenges.md
?? codex/goals/canvases/game/fill_canvas_team_challenges.yaml
?? codex/reports/game/team_challenges.md
?? codex/reports/game/team_challenges.verify.log
?? supabase/migrations/20261229233000_team_challenges.sql
?? supabase/sql_checks/team_challenges_checks.sql
```

<!-- AUTO_VERIFY_END -->
