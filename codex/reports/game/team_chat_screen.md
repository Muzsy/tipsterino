**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `team_chat_screen`
* **Kapcsolódó canvas:** `canvases/game/team_chat_screen.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_team_chat_screen.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-sxq19o`
* **Fókusz terület:** App

## 2) Scope
### 2.1 Cél
* A csapat tagjai az appban írhatnak egymásnak, és ott látják a csapatmeccs híreit.

### 2.2 Nem-cél (explicit)
* Push értesítés, képküldés, jogi szövegek.

## 3) Változások összefoglalója
* **App:** `/team/chat` útvonal, `TeamChatRepository`, jelzések; közös `MessageInputBar`.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Képernyőképek telefonméretben, magyarul, Matricás kinézetben átnézve.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `TeamChatScreen` | Az üzenetek, a törölt üzenet helye és a csapathírek olvashatók, a régebbiek görgetésre betöltődnek. | `teams_test.dart` |
| #2 | PASS | `TeamChatScreen._send` | Az el nem küldött üzenet a mezőben marad, és látszik az oka. | `teams_test.dart` |
| #3 | PASS | `TeamChatScreen._openMenu` | Üzenetet a kapitány törölhet, bárki jelenthet. | `teams_test.dart` |
| #4 | PASS | `unreadTeamMessagesProvider`, `NoticeHost` | Az olvasatlan üzenet számmal és felugró jelzéssel látszik, a megnyitott chatben nem. | `teams_test.dart` |

## 8) Advisory notes
* Az élő frissítés valódi Supabase-zel és telefonon még nem próbált.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T23:04:19+00:00 → 2026-12-26T23:05:45+00:00 (86s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/team_chat_screen.verify.log`
- git: `claude/project-thread-sxq19o@640718d`
- módosított fájlok (git status): 26

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  24 +++-
 app/lib/l10n/app_hu.arb                            |  24 +++-
 app/lib/l10n/app_localizations.dart                |  90 ++++++++++++
 app/lib/l10n/app_localizations_en.dart             |  61 ++++++++
 app/lib/l10n/app_localizations_hu.dart             |  61 ++++++++
 app/lib/src/app/router/app_router.dart             |   6 +
 .../chat/presentation/screens/chat_screen.dart     |  81 +----------
 .../presentation/state/news_provider.dart          |  12 +-
 .../presentation/widgets/notice_host.dart          |  13 +-
 .../presentation/screens/profile_screen.dart       |   4 +-
 .../teams/presentation/screens/team_screen.dart    |  10 ++
 .../teams/presentation/state/teams_providers.dart  |  36 +++++
 .../features/teams/presentation/team_labels.dart   |  40 +++++-
 app/test/widget/teams_test.dart                    | 155 +++++++++++++++++++++
 docs/architect/style_guide.md                      |   2 +-
 docs/core_logic/teams.md                           |   1 +
 16 files changed, 533 insertions(+), 87 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/app/router/app_router.dart
 M app/lib/src/features/chat/presentation/screens/chat_screen.dart
 M app/lib/src/features/notifications/presentation/state/news_provider.dart
 M app/lib/src/features/notifications/presentation/widgets/notice_host.dart
 M app/lib/src/features/profile/presentation/screens/profile_screen.dart
 M app/lib/src/features/teams/presentation/screens/team_screen.dart
 M app/lib/src/features/teams/presentation/state/teams_providers.dart
 M app/lib/src/features/teams/presentation/team_labels.dart
 M app/test/widget/teams_test.dart
 M docs/architect/style_guide.md
 M docs/core_logic/teams.md
?? app/lib/src/features/chat/presentation/widgets/
?? app/lib/src/features/teams/data/team_chat_repository.dart
?? app/lib/src/features/teams/domain/team_message.dart
?? app/lib/src/features/teams/presentation/screens/team_chat_screen.dart
?? app/test/support/fake_team_chat_repository.dart
?? canvases/game/team_chat_screen.md
?? codex/codex_checklist/game/team_chat_screen.md
?? codex/goals/canvases/game/fill_canvas_team_chat_screen.yaml
?? codex/reports/game/team_chat_screen.md
?? codex/reports/game/team_chat_screen.verify.log
```

<!-- AUTO_VERIFY_END -->
