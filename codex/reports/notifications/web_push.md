**PASS**

## 1) Meta
* **Task slug:** `web_push`
* **Kapcsolódó canvas:** `canvases/notifications/web_push.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/notifications/fill_canvas_web_push.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-e93s4z`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* Értesítés a böngészőben, amikor az oldal nincs nyitva.

### 2.2 Nem-cél (explicit)
* Mobilappok. A bekapcsolás (`push_enabled`) a jogi szöveg jóváhagyása után, külön PR-ben.

## 3) Változások összefoglalója
* **DB:** feliratkozások és küldési sor, kikapcsolva.
* **Edge Function:** `send-push`, külső csomag nélküli titkosítással.
* **UI:** kapcsoló a Beállításokban, service worker.
* **Kiadás:** a kulcsokat a kiadó script hozza létre.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* `check_functions.sh`: PASS.
* Kézi próba Chromiumban: bekapcsolás, megjelenítés nyitott, háttérben lévő és bezárt oldalnál, koppintás. A gyártók valódi kiszolgálóit és valódi telefont nem próbáltunk.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `20261227220000_push.sql` | `push_checks.sql` |
| #2 | PASS | `web_push.ts`, `notification.ts` | `web_push_test.ts`, `check_push.sh` |
| #3 | PASS | `push_provider.dart`, `settings_screen.dart` | `push_test.dart` |
| #4 | PASS | `push_provider.dart` | `push_test.dart`, `push_checks.sql` |
| #5 | PASS | `vps_release.sh`, `push_keys.sh` | `check_push.sh` a CI-ban; a szerveren még nem futott |

## 6) Lokalizáció
Négy új kulcs az appban, a szerver szövegei magyarul és angolul.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T18:31:35+00:00 → 2026-12-27T18:33:53+00:00 (138s)
- parancs: `./scripts/check.sh`
- log: `/root/tipsterino/codex/reports/notifications/web_push.verify.log`
- git: `claude/project-thread-e93s4z@d71cadd`
- módosított fájlok (git status): 34

**git diff --stat**

```text
 .github/workflows/ci_db.yml                        |   7 +-
 app/lib/l10n/app_en.arb                            |   4 +
 app/lib/l10n/app_hu.arb                            |   4 +
 app/lib/l10n/app_localizations.dart                |  61 ++-
 app/lib/l10n/app_localizations_en.dart             | 431 +++++++++++++-------
 app/lib/l10n/app_localizations_hu.dart             | 443 +++++++++++++--------
 .../src/features/notifications/notifications.dart  |   1 +
 .../presentation/widgets/notice_host.dart          |  10 +
 .../presentation/screens/settings_screen.dart      |  40 ++
 .../presentation/widgets/install_tile.dart         |  52 +--
 docs/core_logic/notifications.md                   |   2 +-
 docs/setup/vps_supabase.md                         |   1 +
 scripts/vps_release.sh                             |  26 +-
 supabase/config.toml                               |   4 +
 supabase/functions/.env.example                    |   3 +
 15 files changed, 728 insertions(+), 361 deletions(-)
```

**git status --porcelain (preview)**

```text
 M .github/workflows/ci_db.yml
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/features/notifications/notifications.dart
 M app/lib/src/features/notifications/presentation/widgets/notice_host.dart
 M app/lib/src/features/settings/presentation/screens/settings_screen.dart
 M app/lib/src/features/settings/presentation/widgets/install_tile.dart
 M docs/core_logic/notifications.md
 M docs/setup/vps_supabase.md
 M scripts/vps_release.sh
 M supabase/config.toml
 M supabase/functions/.env.example
?? app/lib/src/core/browser/push_browser.dart
?? app/lib/src/core/browser/push_browser_none.dart
?? app/lib/src/core/browser/push_browser_web.dart
?? app/lib/src/features/notifications/data/
?? app/lib/src/features/notifications/presentation/state/push_provider.dart
?? app/test/widget/push_test.dart
?? app/web/push-worker.js
?? canvases/notifications/web_push.md
?? codex/codex_checklist/notifications/web_push.md
?? codex/goals/canvases/notifications/fill_canvas_web_push.yaml
?? codex/reports/notifications/web_push.md
?? codex/reports/notifications/web_push.verify.log
?? docs/core_logic/push.md
?? scripts/check_push.sh
?? scripts/push_keys.sh
?? scripts/push_receiver.mjs
?? supabase/functions/send-push/
?? supabase/migrations/20261227220000_push.sql
?? supabase/sql_checks/push_checks.sql
```

<!-- AUTO_VERIFY_END -->
