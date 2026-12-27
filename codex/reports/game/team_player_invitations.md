**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `team_player_invitations`
* **Kapcsolódó canvas:** `canvases/game/team_player_invitations.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_team_player_invitations.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-sxq19o`
* **Fókusz terület:** App, adatbázis

## 2) Scope
### 2.1 Cél
* Barát egy gombbal, bárki más felhasználónévre keresve meghívható a csapatba; a meghívott a harang alatt vagy a csapat oldalán válaszol.

### 2.2 Nem-cél (explicit)
* Jogi szövegek (közös tervezetben, külön jóváhagyással), push értesítés, csapatok keresése.

## 3) Változások összefoglalója
* **Adatbázis:** `team_invitations` tábla, meghívó és válaszoló függvények, napi takarítás.
* **App:** új meghívó oldal, válasz a harang alatt és a csapat oldalán, felugró jelzés, csapatlinkes regisztráció folytatása.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A képernyők mind a hat kinézetben képernyőképen átnézve, világos módban.
* Az SQL-ellenőrzések helyi PostgreSQL 16-on futottak.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `list_team_invitees()`, `invite_to_team()`, `TeamInviteScreen` | Barát egy koppintással meghívható, más játékos név szerint megtalálható. | `team_invitations_checks.sql`, `teams_test.dart` |
| #2 | PASS | `TeamInvitationAnswer`, `NoticeHost`, `EventsInboxScreen` | A meghívott jelzést kap, és egy koppintással válaszol. | `notices_test.dart`, `teams_test.dart` |
| #3 | PASS | `can_invite_to_team()`, `team_invite_state()` | Tiltás, napi korlát és elutasítás utáni szünet érvényesül. | `team_invitations_checks.sql` |
| #4 | PASS | `startPathProvider` | A linkről regisztráló a csapatához jut. | `teams_test.dart` |

## 8) Advisory notes
* Valódi Supabase Realtime-mal és telefonon még nem próbált.
* A jogi szöveg jóváhagyása még hátravan.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T09:02:51+00:00 → 2026-12-27T09:04:41+00:00 (110s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/team_player_invitations.verify.log`
- git: `claude/project-thread-sxq19o@ae72830`
- módosított fájlok (git status): 31

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  19 +-
 app/lib/l10n/app_hu.arb                            |  19 +-
 app/lib/l10n/app_localizations.dart                |  68 +++++-
 app/lib/l10n/app_localizations_en.dart             |  42 +++-
 app/lib/l10n/app_localizations_hu.dart             |  40 +++-
 .../presentation/screens/auth_callback_screen.dart |  10 +-
 .../presentation/screens/events_inbox_screen.dart  |  40 +++-
 .../screens/invite_friends_screen.dart             |  27 ++-
 .../presentation/state/invites_providers.dart      |  33 +++
 .../presentation/widgets/invite_link_view.dart     |  40 ++--
 .../presentation/state/news_provider.dart          |  14 +-
 .../presentation/widgets/notice_host.dart          |  32 ++-
 .../src/features/teams/data/teams_repository.dart  |  49 +++-
 .../presentation/screens/team_invite_screen.dart   | 251 ++++++++++++++++++---
 .../teams/presentation/screens/team_screen.dart    |  54 +++++
 .../teams/presentation/state/teams_providers.dart  |  27 ++-
 app/test/support/fake_teams_repository.dart        |  62 +++++
 app/test/widget/notices_test.dart                  |  38 ++++
 app/test/widget/teams_test.dart                    | 135 +++++++++++
 docs/core_logic/notifications.md                   |   6 +-
 docs/core_logic/teams.md                           |  12 +-
 docs/qa/db_checks.md                               |   2 +
 22 files changed, 927 insertions(+), 93 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/features/auth/presentation/screens/auth_callback_screen.dart
 M app/lib/src/features/events/presentation/screens/events_inbox_screen.dart
 M app/lib/src/features/invites/presentation/screens/invite_friends_screen.dart
 M app/lib/src/features/invites/presentation/state/invites_providers.dart
 M app/lib/src/features/invites/presentation/widgets/invite_link_view.dart
 M app/lib/src/features/notifications/presentation/state/news_provider.dart
 M app/lib/src/features/notifications/presentation/widgets/notice_host.dart
 M app/lib/src/features/teams/data/teams_repository.dart
 M app/lib/src/features/teams/presentation/screens/team_invite_screen.dart
 M app/lib/src/features/teams/presentation/screens/team_screen.dart
 M app/lib/src/features/teams/presentation/state/teams_providers.dart
 M app/test/support/fake_teams_repository.dart
 M app/test/widget/notices_test.dart
 M app/test/widget/teams_test.dart
 M docs/core_logic/notifications.md
 M docs/core_logic/teams.md
 M docs/qa/db_checks.md
?? app/lib/src/features/teams/domain/team_invitation.dart
?? app/lib/src/features/teams/presentation/widgets/team_invitation_answer.dart
?? canvases/game/team_player_invitations.md
?? codex/codex_checklist/game/team_player_invitations.md
?? codex/goals/canvases/game/fill_canvas_team_player_invitations.yaml
?? codex/reports/game/team_player_invitations.md
?? codex/reports/game/team_player_invitations.verify.log
?? supabase/migrations/20261227180000_team_invitations.sql
?? supabase/sql_checks/team_invitations_checks.sql
```

<!-- AUTO_VERIFY_END -->
