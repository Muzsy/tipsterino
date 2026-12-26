**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `in_app_notices`
* **Kapcsolódó canvas:** `canvases/notifications/in_app_notices.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/notifications/fill_canvas_in_app_notices.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-e93s4z`
* **Fókusz terület:** UI, adatbázis

## 2) Scope
### 2.1 Cél
* Üzenet, barátkérés és kihívás akkor is feltűnik, ha a felhasználó éppen más oldalon van.

### 2.2 Nem-cél (explicit)
* Értesítés bezárt app vagy böngésző mellett (push); az Események lista tartalmának bővítése.

## 3) Változások összefoglalója
* Az ok: az olvasatlan üzenetek számát csak a Barátok oldal mutatta, a harang az üzeneteket nem számolta, és csak betöltéskor frissült.
* Számláló a Profil menüponton, a Barátok és a Kihívások során; felugró jelzés minden képernyő tetején.
* A `user_events` bekerül a Realtime-publikációba, hogy a kihívás is azonnal jelezzen.
* A szabályok: `docs/core_logic/notifications.md`.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A Profil oldal képe a jelzéssel átnézve: Lelátó 390, Matricás 1280 képpont szélesen, sötét módban.
* Az élő frissítést valódi Supabase ellen a `ci_db.yml` próbálja; telefonon nem próbált.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Számláló a menüben, a Profil oldalon és a harangon, frissítés nélkül | PASS | `app_shell.dart`, `news_provider.dart` | `notices_test.dart` |
| #2 Felugró jelzés új üzenetről, barátkérésről és kihívásról | PASS | `notice_host.dart` | `notices_test.dart` |
| #3 Megnyitás után eltűnik | PASS | `challenge_screen.dart`, `chat_screen.dart` | `notices_test.dart`, `profile_integration_test.dart` |
| #4 A `user_events` a Realtime-publikációban | PASS | `20261227020000_user_events_realtime.sql` | `bonus_system_user_events_db_contract_checks.sql` |

## 6) Lokalizáció
Új kulcsok magyarul és angolul: `notice_*`.

## 8) Advisory notes
* A menün kívüli képernyőkön (barátok, beszélgetés, kihívás) csak a felugró jelzés látszik, a számláló nem.
* A kihívás jelzésének szövege nem nevezi meg a másik felet, mert az esemény nem tartalmazza.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T22:05:13+00:00 → 2026-12-26T22:06:37+00:00 (84s)
- parancs: `./scripts/check.sh`
- log: `/root/tipsterino/codex/reports/notifications/in_app_notices.verify.log`
- git: `claude/project-thread-e93s4z@6f7ce6e`
- módosított fájlok (git status): 35

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  9 +++++
 app/lib/l10n/app_hu.arb                            |  9 +++++
 app/lib/l10n/app_localizations.dart                | 18 +++++++++
 app/lib/l10n/app_localizations_en.dart             | 13 ++++++
 app/lib/l10n/app_localizations_hu.dart             | 13 ++++++
 app/lib/src/app/app.dart                           |  2 +
 app/lib/src/app/router/app_shell.dart              | 22 ++++++++---
 .../presentation/screens/challenge_screen.dart     | 25 ++++++++++++
 .../presentation/widgets/challenge_tile.dart       | 14 +++++--
 .../src/features/chat/data/chat_repository.dart    | 46 +++++-----------------
 .../events/application/user_events_provider.dart   |  9 +++++
 .../events/data/user_events_repository.dart        | 22 ++++++++++-
 .../home/presentation/screens/home_screen.dart     | 10 ++---
 .../home/presentation/state/home_providers.dart    |  7 ----
 .../presentation/screens/profile_screen.dart       | 12 +++++-
 app/test/integration/profile_integration_test.dart | 23 ++++++++++-
 app/test/widget/events_inbox_daily_bonus_test.dart |  2 +-
 app/test/widget/events_inbox_data_flow_test.dart   |  2 +-
 app/test/widget/events_inbox_filter_test.dart      |  2 +-
 ...s_inbox_mark_all_read_partial_failure_test.dart |  2 +-
 ...ents_inbox_mark_all_read_refresh_lock_test.dart |  2 +-
 .../widget/events_inbox_mark_all_read_test.dart    |  2 +-
 app/test/widget/home_screen_test.dart              | 10 ++++-
 docs/architect/style_guide.md                      |  2 +
 ...bonus_system_user_events_db_contract_checks.sql |  8 ++++
 25 files changed, 213 insertions(+), 73 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/app/app.dart
 M app/lib/src/app/router/app_shell.dart
 M app/lib/src/features/challenges/presentation/screens/challenge_screen.dart
 M app/lib/src/features/challenges/presentation/widgets/challenge_tile.dart
 M app/lib/src/features/chat/data/chat_repository.dart
 M app/lib/src/features/events/application/user_events_provider.dart
 M app/lib/src/features/events/data/user_events_repository.dart
 M app/lib/src/features/home/presentation/screens/home_screen.dart
 M app/lib/src/features/home/presentation/state/home_providers.dart
 M app/lib/src/features/profile/presentation/screens/profile_screen.dart
 M app/test/integration/profile_integration_test.dart
 M app/test/widget/events_inbox_daily_bonus_test.dart
 M app/test/widget/events_inbox_data_flow_test.dart
 M app/test/widget/events_inbox_filter_test.dart
 M app/test/widget/events_inbox_mark_all_read_partial_failure_test.dart
 M app/test/widget/events_inbox_mark_all_read_refresh_lock_test.dart
 M app/test/widget/events_inbox_mark_all_read_test.dart
 M app/test/widget/home_screen_test.dart
 M docs/architect/style_guide.md
 M supabase/sql_checks/bonus_system_user_events_db_contract_checks.sql
?? app/lib/src/core/clients/live_query.dart
?? app/lib/src/features/notifications/
?? app/test/support/test_event.dart
?? app/test/widget/notices_test.dart
?? canvases/notifications/
?? codex/codex_checklist/notifications/
?? codex/goals/canvases/notifications/
?? codex/reports/notifications/
?? docs/core_logic/notifications.md
?? supabase/migrations/20261227020000_user_events_realtime.sql
```

<!-- AUTO_VERIFY_END -->
