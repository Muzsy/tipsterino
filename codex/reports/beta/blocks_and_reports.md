**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `blocks_and_reports`
* **Kapcsolódó canvas:** `canvases/beta/blocks_and_reports.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/beta/fill_canvas_blocks_and_reports.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/beta-block-report`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* A felhasználó letilthat másokat, jelenthet kapott üzenetet és profilt, és látja az olvasatlan üzenetek számát.

### 2.2 Nem-cél (explicit)
* moderátori képernyő, értesítés a döntésről és fórum (7. szakasz), más felhasználó profiloldala (következő PR).

## 3) Változások összefoglalója
* **DB:** `blocks`, `reports`, öt új függvény, szűkített `public_profiles`.
* **App:** új `safety` rész, bővített csevegés és barátlista, közös `ProfileAvatar`.
* **CI:** új élő teszt a `CI - DB`-ben.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az összes SQL-teszt helyi PostgreSQL 16-on, pótolt Supabase-sémákkal: PASS.
* Valódi Supabase ellen a `CI - DB` futtatja.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Tiltás után a két fél sehol sem látja egymást, és nem küldhet kérést vagy üzenetet. | PASS | `20261225172000_blocks_and_reports.sql` | `blocks_and_reports_checks.sql`, `safety_integration_test.dart` |
| #2 A letiltott nem tudja lekérdezni a tiltást. | PASS | `list_blocked_users`, visszavont táblajogok | `blocks_and_reports_checks.sql` |
| #3 Csak kapott üzenet jelenthető, ugyanaz egyszer, és a jelentésben csak az az üzenet szerepel. | PASS | `report_content` | `blocks_and_reports_checks.sql`, `safety_integration_test.dart` |
| #4 A barátság megszűnésekor a mező letilt, a szöveg megmarad; hálózati hibánál „Újra” gomb van. | PASS | `chat_screen.dart` | `chat_screen_test.dart` |
| #5 A letiltott felhasználók listája a beállításokból nyílik, és feloldható. | PASS | `blocked_users_screen.dart` | `blocked_users_test.dart` |
| #6 A barátlista mutatja az olvasatlan üzenetek számát. | PASS | `watchUnreadCounts` | `safety_integration_test.dart` |

## 6) Lokalizáció
Új kulcsok magyarul és angolul: `safety_*`, `friends_withdraw_*`, `friends_unread`. Javított szöveg: `friends_remove_confirm_message`, `chat_error_not_friends`.

## 8) Advisory notes
* A jelentéseket a 7. szakaszig a Supabase SQL-szerkesztőjében kell átnézni, lásd `docs/data_model/blocks_and_reports_doc.md`.
* Kijelentkezve a letiltott is látja a felhasználónevet, mert a nézet vendégnek is nyilvános.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T15:29:12+00:00 → 2026-12-25T15:30:03+00:00 (51s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/beta/blocks_and_reports.verify.log`
- git: `claude/beta-block-report@e817ca8`
- módosított fájlok (git status): 41

**git status --porcelain (preview)**

```text
M  .github/workflows/ci_db.yml
M  app/lib/l10n/app_en.arb
M  app/lib/l10n/app_hu.arb
M  app/lib/l10n/app_localizations.dart
M  app/lib/l10n/app_localizations_en.dart
M  app/lib/l10n/app_localizations_hu.dart
M  app/lib/src/app/router/app_router.dart
M  app/lib/src/features/chat/data/chat_repository.dart
M  app/lib/src/features/chat/domain/chat_message.dart
M  app/lib/src/features/chat/presentation/screens/chat_screen.dart
M  app/lib/src/features/chat/providers/chat_providers.dart
M  app/lib/src/features/friends/data/friends_repository.dart
M  app/lib/src/features/friends/domain/friend_search_result.dart
M  app/lib/src/features/friends/domain/friendship.dart
M  app/lib/src/features/friends/presentation/screens/friends_screen.dart
M  app/lib/src/features/friends/presentation/widgets/friend_list_item.dart
M  app/lib/src/features/friends/presentation/widgets/friend_request_item.dart
M  app/lib/src/features/friends/presentation/widgets/friend_search_result_item.dart
A  app/lib/src/features/friends/presentation/widgets/profile_avatar.dart
M  app/lib/src/features/friends/providers/friends_providers.dart
A  app/lib/src/features/safety/data/safety_repository.dart
A  app/lib/src/features/safety/presentation/blocked_users_screen.dart
A  app/lib/src/features/safety/presentation/report_dialog.dart
A  app/lib/src/features/safety/presentation/safety_actions.dart
A  app/lib/src/features/safety/presentation/safety_providers.dart
M  app/lib/src/features/settings/presentation/screens/settings_screen.dart
A  app/test/integration/safety_integration_test.dart
A  app/test/support/fake_safety_repository.dart
A  app/test/widget/blocked_users_test.dart
M  app/test/widgets/chat_screen_test.dart
M  app/test/widgets/friend_search_result_item_test.dart
A  docs/data_model/blocks_and_reports_doc.md
M  docs/data_model/profiles_table_doc.md
M  docs/qa/db_checks.md
A  supabase/migrations/20261225172000_blocks_and_reports.sql
A  supabase/sql_checks/blocks_and_reports_checks.sql
?? canvases/beta/blocks_and_reports.md
?? codex/codex_checklist/beta/blocks_and_reports.md
?? codex/goals/canvases/beta/fill_canvas_blocks_and_reports.yaml
?? codex/reports/beta/blocks_and_reports.md
?? codex/reports/beta/blocks_and_reports.verify.log
```

<!-- AUTO_VERIFY_END -->
