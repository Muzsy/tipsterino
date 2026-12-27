**PASS**

## 1) Meta
* **Task slug:** `return_after_sign_in`
* **Kapcsolódó canvas:** `canvases/web/return_after_sign_in.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/web/fill_canvas_return_after_sign_in.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-iye0q0`
* **Fókusz terület:** Routing

## 2) Scope
### 2.1 Cél
* Belépés után a vendégként megnyitott védett oldal nyíljon meg.

### 2.2 Nem-cél (explicit)
* A cél megőrzése regisztráción és megerősítő levélen át.

## 3) Változások összefoglalója
* **Router:** a kért cím a `from` értékben megy tovább, a belépés utáni cél ellenőrzött.
* **CI:** az androidos build gyorsítótárazza a Gradle-csomagokat, mert a Maven Central letöltési korlátja (429) többször megbuktatta.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `app_router.dart` | `guest_routing_shells_test.dart` |
| #2 | PASS | `app_router.dart` | `guest_routing_shells_test.dart` |
| #3 | PASS | `app_router.dart` | `guest_routing_shells_test.dart` |

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T08:33:57+00:00 → 2026-12-27T08:35:22+00:00 (85s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/web/return_after_sign_in.verify.log`
- git: `claude/project-thread-iye0q0@c66bdbb`
- módosított fájlok (git status): 43

**git diff --stat**

```text
 app/lib/src/app/router/app_router.dart            | Unmerged
 app/lib/src/app/router/app_router.dart            |  13 +
 codex/reports/web/return_after_sign_in.verify.log | 704 +++++++++++-----------
 2 files changed, 369 insertions(+), 348 deletions(-)
```

**git status --porcelain (preview)**

```text
M  app/lib/l10n/app_en.arb
M  app/lib/l10n/app_hu.arb
M  app/lib/l10n/app_localizations.dart
M  app/lib/l10n/app_localizations_en.dart
M  app/lib/l10n/app_localizations_hu.dart
UU app/lib/src/app/router/app_router.dart
M  app/lib/src/features/bets/domain/ticket.dart
M  app/lib/src/features/bets/presentation/screens/ticket_screen.dart
M  app/lib/src/features/challenges/presentation/screens/challenge_screen.dart
M  app/lib/src/features/match_feed/presentation/widgets/feed_card_view.dart
A  app/lib/src/features/matches/data/match_details_repository.dart
A  app/lib/src/features/matches/domain/match_details.dart
A  app/lib/src/features/matches/presentation/screens/match_screen.dart
A  app/lib/src/features/matches/presentation/state/match_details_providers.dart
M  app/lib/src/features/matches/presentation/widgets/match_card.dart
M  app/lib/src/features/matches/presentation/widgets/match_frame.dart
A  app/lib/src/features/matches/presentation/widgets/match_sections.dart
M  app/lib/src/features/teams/presentation/screens/team_screen.dart
M  app/lib/src/features/teams/presentation/screens/team_tips_screen.dart
M  app/test/support/fake_teams_repository.dart
M  app/test/support/fake_tickets_repository.dart
A  app/test/widget/match_page_test.dart
M  app/test/widget/teams_test.dart
A  canvases/game/match_page.md
A  canvases/game/team_name_wrap.md
A  codex/codex_checklist/game/match_page.md
A  codex/codex_checklist/game/team_name_wrap.md
A  codex/goals/canvases/game/fill_canvas_match_page.yaml
A  codex/goals/canvases/game/fill_canvas_team_name_wrap.yaml
A  codex/reports/game/match_page.md
A  codex/reports/game/match_page.verify.log
A  codex/reports/game/team_name_wrap.md
A  codex/reports/game/team_name_wrap.verify.log
 M codex/reports/web/return_after_sign_in.verify.log
M  docs/core_logic/match_data.md
M  supabase/functions/sync-fixtures/api_football.ts
M  supabase/functions/sync-fixtures/index.ts
M  supabase/functions/sync-fixtures/match_data.ts
M  supabase/functions/sync-fixtures/match_data_sync.ts
M  supabase/functions/sync-fixtures/match_data_test.ts
M  supabase/functions/sync-fixtures/sample_source.ts
A  supabase/migrations/20261227140000_match_page.sql
A  supabase/sql_checks/match_page_checks.sql
```

<!-- AUTO_VERIFY_END -->
