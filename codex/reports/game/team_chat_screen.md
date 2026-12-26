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
- futás: 2026-12-26T23:08:04+00:00 → 2026-12-26T23:09:40+00:00 (96s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/team_chat_screen.verify.log`
- git: `claude/project-thread-sxq19o@8e570dc`
- módosított fájlok (git status): 56

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            | Unmerged
 app/lib/l10n/app_en.arb                            |  37 +-
 app/lib/l10n/app_hu.arb                            | Unmerged
 app/lib/l10n/app_hu.arb                            |  37 +-
 app/lib/l10n/app_localizations.dart                | Unmerged
 app/lib/l10n/app_localizations.dart                | 217 ++++++-
 app/lib/l10n/app_localizations_en.dart             | Unmerged
 app/lib/l10n/app_localizations_en.dart             | 408 +++++++-------
 app/lib/l10n/app_localizations_hu.dart             | Unmerged
 app/lib/l10n/app_localizations_hu.dart             | 409 +++++++-------
 .../presentation/screens/events_inbox_screen.dart  | Unmerged
 .../presentation/screens/events_inbox_screen.dart  |  10 +
 .../home/presentation/screens/home_screen.dart     | Unmerged
 .../home/presentation/screens/home_screen.dart     |   4 +
 codex/reports/game/team_chat_screen.verify.log     | 623 +++++++++++----------
 8 files changed, 1039 insertions(+), 706 deletions(-)
```

**git status --porcelain (preview)**

```text
A  app/assets/reactions/LICENSE.txt
A  app/assets/reactions/clap.svg
A  app/assets/reactions/fire.svg
A  app/assets/reactions/shock.svg
A  app/assets/reactions/sweat.svg
UU app/lib/l10n/app_en.arb
UU app/lib/l10n/app_hu.arb
UU app/lib/l10n/app_localizations.dart
UU app/lib/l10n/app_localizations_en.dart
UU app/lib/l10n/app_localizations_hu.dart
M  app/lib/src/app/router/app_router.dart
M  app/lib/src/features/challenges/presentation/screens/challenges_screen.dart
M  app/lib/src/features/challenges/presentation/state/challenges_providers.dart
UU app/lib/src/features/events/presentation/screens/events_inbox_screen.dart
UU app/lib/src/features/home/presentation/screens/home_screen.dart
A  app/lib/src/features/match_feed/data/match_feed_repository.dart
A  app/lib/src/features/match_feed/domain/match_card.dart
A  app/lib/src/features/match_feed/presentation/screens/match_feed_screen.dart
A  app/lib/src/features/match_feed/presentation/state/match_feed_providers.dart
A  app/lib/src/features/match_feed/presentation/widgets/feed_card_list.dart
A  app/lib/src/features/match_feed/presentation/widgets/feed_card_view.dart
A  app/lib/src/features/match_feed/presentation/widgets/feed_invite_card.dart
A  app/lib/src/features/match_feed/presentation/widgets/match_feed_block.dart
A  app/lib/src/features/match_feed/presentation/widgets/outcome_column.dart
A  app/lib/src/features/match_feed/presentation/widgets/reaction_icon.dart
A  app/lib/src/features/match_feed/presentation/widgets/reaction_sheet.dart
M  app/lib/src/features/settings/presentation/screens/settings_screen.dart
M  app/pubspec.yaml
A  app/test/support/fake_match_feed_repository.dart
M  app/test/widget/challenges_test.dart
M  app/test/widget/events_inbox_filter_test.dart
A  app/test/widget/match_feed_test.dart
A  canvases/game/match_feed_screen.md
A  canvases/game/match_feed_server.md
A  canvases/notifications/challenge_tab_news.md
A  codex/codex_checklist/game/match_feed_screen.md
A  codex/codex_checklist/game/match_feed_server.md
A  codex/codex_checklist/notifications/challenge_tab_news.md
A  codex/goals/canvases/game/fill_canvas_match_feed_screen.yaml
A  codex/goals/canvases/game/fill_canvas_match_feed_server.yaml
A  codex/goals/canvases/notifications/fill_canvas_challenge_tab_news.yaml
A  codex/reports/game/match_feed_screen.md
A  codex/reports/game/match_feed_screen.verify.log
A  codex/reports/game/match_feed_server.md
A  codex/reports/game/match_feed_server.verify.log
 M codex/reports/game/team_chat_screen.verify.log
A  codex/reports/notifications/challenge_tab_news.md
A  codex/reports/notifications/challenge_tab_news.verify.log
A  docs/core_logic/match_feed.md
M  docs/core_logic/notifications.md
M  docs/data_model/app_settings_table_doc.md
M  docs/data_model/profile_stats_doc.md
M  docs/data_model/user_events_table_doc.md
M  docs/qa/db_checks.md
A  supabase/migrations/20261227115000_match_feed.sql
A  supabase/sql_checks/match_feed_checks.sql
```

<!-- AUTO_VERIFY_END -->
