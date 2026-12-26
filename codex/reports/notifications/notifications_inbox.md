**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `notifications_inbox`
* **Kapcsolódó canvas:** `canvases/notifications/notifications_inbox.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/notifications/fill_canvas_notifications_inbox.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-e93s4z`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* A beszélgetés bárhonnan legfeljebb két koppintás, a jelzések pedig könnyen eltűnnek.

### 2.2 Nem-cél (explicit)
* Push értesítés; esemény a barátkérés elfogadásáról; új adatbázistábla.

## 3) Változások összefoglalója
* Az Események között ott vannak a beszélgetések és a barátkérések is.
* Harang minden fő oldalon, a Profil fülön szám helyett pont.
* A Barátok sora a beszélgetést nyitja meg, az avatar a profilt.
* Olvasottá tétel után a számlálók azonnal frissülnek; a szelvény megnyitása is olvasottá teszi az eseményét.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A Profil és az Események oldal képe átnézve, 390 képpont szélesen, a Matricás kinézetben.
* A lekérdezést valódi Supabase ellen a `ci_db.yml` próbálja; telefonon nem próbált.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Üzenet, barátkérés és kihívás az Események között, egy koppintással megnyitva; beszélgetésenként egy sor | PASS | `events_inbox_screen.dart` | `notices_test.dart` |
| #2 Harang minden fő oldalon; a Barátok sora a beszélgetést nyitja meg | PASS | `notifications_bell.dart`, `friend_list_item.dart` | `notices_test.dart`, `friends_screen_test.dart` |
| #3 Megnyitás és „mindet olvasottként” után minden számláló azonnal frissül, a be nem töltött eseményeké is | PASS | `reads_events.dart`, `user_events_provider.dart`, `chat_screen.dart` | `notices_test.dart`, `events_inbox_mark_all_read*_test.dart` |
| #4 A harang és a Profil fül nem mutatja kétszer ugyanazt a számot | PASS | `app_shell.dart`, `news_provider.dart` | `notices_test.dart` |

## 6) Lokalizáció
Új kulcsok magyarul és angolul: `friends_open_profile`, `friends_answer_request`.

## 8) Advisory notes
* A már olvasott beszélgetések közül az utolsó 200 kapott üzenet feladói látszanak.
* A barátkérés jelzése a válaszig megmarad.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T22:59:48+00:00 → 2026-12-26T23:01:31+00:00 (103s)
- parancs: `./scripts/check.sh`
- log: `/root/tipsterino/codex/reports/notifications/notifications_inbox.verify.log`
- git: `claude/project-thread-e93s4z@51e92d9`
- módosított fájlok (git status): 36

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |   2 +
 app/lib/l10n/app_hu.arb                            |   2 +
 app/lib/l10n/app_localizations.dart                |  12 ++
 app/lib/l10n/app_localizations_en.dart             |   6 +
 app/lib/l10n/app_localizations_hu.dart             |   6 +
 app/lib/src/app/router/app_shell.dart              |  87 ++++-----
 .../bets/presentation/screens/bets_screen.dart     |   2 +
 .../bets/presentation/screens/ticket_screen.dart   |  52 +++---
 .../presentation/screens/challenge_screen.dart     | 105 +++++------
 .../src/features/chat/data/chat_repository.dart    |  25 +++
 .../chat/presentation/screens/chat_screen.dart     |   7 +-
 .../features/chat/providers/chat_providers.dart    |  12 ++
 .../events/application/user_events_provider.dart   |  56 ++++--
 .../src/features/events/domain/events_filter.dart  |   5 +
 .../presentation/screens/events_inbox_screen.dart  | 194 ++++++++++++++++++---
 .../presentation/widgets/friend_list_item.dart     |  12 +-
 .../home/presentation/screens/home_screen.dart     |  25 +--
 .../presentation/screens/leaderboard_screen.dart   |   6 +-
 .../presentation/screens/matches_screen.dart       |   2 +
 .../src/features/notifications/notifications.dart  |   1 +
 .../presentation/state/news_provider.dart          |  16 +-
 .../presentation/screens/profile_screen.dart       |   1 +
 app/test/integration/safety_integration_test.dart  |   4 +
 app/test/widget/notices_test.dart                  | 180 +++++++++++++++++--
 app/test/widgets/chat_screen_test.dart             |   5 +
 app/test/widgets/friends_screen_test.dart          |  41 ++++-
 docs/architect/style_guide.md                      |   1 +
 docs/core_logic/notifications.md                   |  16 +-
 docs/screens/events_inbox_screen.md                |   7 +-
 29 files changed, 681 insertions(+), 209 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/app/router/app_shell.dart
 M app/lib/src/features/bets/presentation/screens/bets_screen.dart
 M app/lib/src/features/bets/presentation/screens/ticket_screen.dart
 M app/lib/src/features/challenges/presentation/screens/challenge_screen.dart
 M app/lib/src/features/chat/data/chat_repository.dart
 M app/lib/src/features/chat/presentation/screens/chat_screen.dart
 M app/lib/src/features/chat/providers/chat_providers.dart
 M app/lib/src/features/events/application/user_events_provider.dart
 M app/lib/src/features/events/domain/events_filter.dart
 M app/lib/src/features/events/presentation/screens/events_inbox_screen.dart
 M app/lib/src/features/friends/presentation/widgets/friend_list_item.dart
 M app/lib/src/features/home/presentation/screens/home_screen.dart
 M app/lib/src/features/leaderboard/presentation/screens/leaderboard_screen.dart
 M app/lib/src/features/matches/presentation/screens/matches_screen.dart
 M app/lib/src/features/notifications/notifications.dart
 M app/lib/src/features/notifications/presentation/state/news_provider.dart
 M app/lib/src/features/profile/presentation/screens/profile_screen.dart
 M app/test/integration/safety_integration_test.dart
 M app/test/widget/notices_test.dart
 M app/test/widgets/chat_screen_test.dart
 M app/test/widgets/friends_screen_test.dart
 M docs/architect/style_guide.md
 M docs/core_logic/notifications.md
 M docs/screens/events_inbox_screen.md
?? app/lib/src/features/events/presentation/widgets/
?? app/lib/src/features/notifications/presentation/widgets/notifications_bell.dart
?? canvases/notifications/notifications_inbox.md
?? codex/codex_checklist/notifications/notifications_inbox.md
?? codex/goals/canvases/notifications/fill_canvas_notifications_inbox.yaml
?? codex/reports/notifications/notifications_inbox.md
?? codex/reports/notifications/notifications_inbox.verify.log
```

<!-- AUTO_VERIFY_END -->
