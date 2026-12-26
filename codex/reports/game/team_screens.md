**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `team_screens`
* **Kapcsolódó canvas:** `canvases/game/team_screens.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_team_screens.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-sxq19o`
* **Fókusz terület:** App

## 2) Scope
### 2.1 Cél
* Csapat alapítása, meghívó, heti tippek és a tagok kezelése az appban, kikapcsolt állapotban láthatatlanul.

### 2.2 Nem-cél (explicit)
* Csapatchat képernyője, jogi szövegek.

## 3) Változások összefoglalója
* **App:** `features/teams`, négy útvonal, blokk a főoldalon és sor a profilon; közös `InviteLinkView`; a jelentés két új célja.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Képernyőképek telefonméretben, magyarul, Matricás kinézetben átnézve.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `teamsEnabledProvider` | Kikapcsolva a főoldalon, a profilon és a `/team` oldalon sem használható semmi a csapatokból. | `teams_test.dart` |
| #2 | PASS | `TeamScreen`, `TeamMembersScreen`, `TeamInviteScreen` | Alapítás, átnevezés, átadás, eltávolítás, kilépés és meghívás működik, a kapitány jogai csak neki látszanak. | `teams_test.dart` |
| #3 | PASS | `TeamTipsScreen` | Tippelni csak minden meccsre együtt lehet, a kezdés után mindenki tippje és pontja látszik. | `teams_test.dart` |
| #4 | PASS | `InviteLandingScreen` | A csapatmeghívó vendégnek és tagnak is a csapatba vezet. | `teams_test.dart`, `invites_test.dart` |
| #5 | PASS | `NoticeHost`, `newsProvider` | A csapat hírei jelzést adnak, és a csapat oldala olvassa el őket. | `notices_test.dart` |

## 8) Advisory notes
* Valódi Supabase-zel és telefonon még nem próbált.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T22:59:06+00:00 → 2026-12-26T23:00:34+00:00 (88s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/team_screens.verify.log`
- git: `claude/project-thread-sxq19o@6221ff7`
- módosított fájlok (git status): 35

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  97 +++-
 app/lib/l10n/app_hu.arb                            |  97 +++-
 app/lib/l10n/app_localizations.dart                | 493 +++++++++++++++++-
 app/lib/l10n/app_localizations_en.dart             | 551 ++++++++++++++++++---
 app/lib/l10n/app_localizations_hu.dart             | 549 ++++++++++++++++----
 app/lib/src/app/router/app_router.dart             |  27 +
 app/lib/src/app/router/app_shell.dart              |   1 +
 app/lib/src/features/events/domain/user_event.dart |   3 +
 .../presentation/screens/events_inbox_screen.dart  |   7 +
 .../home/presentation/screens/home_screen.dart     |   3 +
 .../features/invites/data/invites_repository.dart  |  12 +-
 app/lib/src/features/invites/domain/invite.dart    |  31 +-
 .../screens/invite_friends_screen.dart             | 110 +---
 .../screens/invite_landing_screen.dart             |  99 +++-
 .../presentation/state/invites_providers.dart      |  18 +-
 .../presentation/state/news_provider.dart          |   7 +-
 .../presentation/widgets/notice_host.dart          |  20 +-
 .../presentation/screens/profile_screen.dart       |  14 +
 .../features/safety/data/safety_repository.dart    |  16 +-
 .../safety/presentation/report_dialog.dart         |  14 +-
 app/test/support/fake_invites_repository.dart      |  10 +-
 app/test/widget/invites_test.dart                  |   4 +-
 app/test/widget/notices_test.dart                  |  20 +
 docs/architect/style_guide.md                      |   1 +
 docs/core_logic/invites.md                         |   2 +-
 docs/core_logic/teams.md                           |  11 +-
 26 files changed, 1880 insertions(+), 337 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/app/router/app_router.dart
 M app/lib/src/app/router/app_shell.dart
 M app/lib/src/features/events/domain/user_event.dart
 M app/lib/src/features/events/presentation/screens/events_inbox_screen.dart
 M app/lib/src/features/home/presentation/screens/home_screen.dart
 M app/lib/src/features/invites/data/invites_repository.dart
 M app/lib/src/features/invites/domain/invite.dart
 M app/lib/src/features/invites/presentation/screens/invite_friends_screen.dart
 M app/lib/src/features/invites/presentation/screens/invite_landing_screen.dart
 M app/lib/src/features/invites/presentation/state/invites_providers.dart
 M app/lib/src/features/notifications/presentation/state/news_provider.dart
 M app/lib/src/features/notifications/presentation/widgets/notice_host.dart
 M app/lib/src/features/profile/presentation/screens/profile_screen.dart
 M app/lib/src/features/safety/data/safety_repository.dart
 M app/lib/src/features/safety/presentation/report_dialog.dart
 M app/test/support/fake_invites_repository.dart
 M app/test/widget/invites_test.dart
 M app/test/widget/notices_test.dart
 M docs/architect/style_guide.md
 M docs/core_logic/invites.md
 M docs/core_logic/teams.md
?? app/lib/src/features/invites/presentation/widgets/
?? app/lib/src/features/teams/
?? app/test/support/fake_teams_repository.dart
?? app/test/widget/teams_test.dart
?? canvases/game/team_screens.md
?? codex/codex_checklist/game/team_screens.md
?? codex/goals/canvases/game/fill_canvas_team_screens.yaml
?? codex/reports/game/team_screens.md
?? codex/reports/game/team_screens.verify.log
```

<!-- AUTO_VERIFY_END -->
