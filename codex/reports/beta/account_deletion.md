**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `account_deletion`
* **Kapcsolódó canvas:** `canvases/beta/account_deletion.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/beta/fill_canvas_account_deletion.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/beta-account-deletion`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* A felhasználó az alkalmazásból, jelszóval megerősítve véglegesen törölheti a fiókját.

### 2.2 Nem-cél (explicit)
* webes törlési kérelem oldala, távoli projekt módosítása.

## 3) Változások összefoglalója
* **DB:** `delete_own_account(p_password)`, csak belépett felhasználónak, 5 perc alatt 5 próbálkozással.
* **App:** `DeleteAccountScreen` a beállításokból, siker után kijelentkeztetéssel.
* **CI:** új élő teszt a `CI - DB`-ben.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az összes SQL-teszt és a párhuzamossági teszt helyi PostgreSQL 16-on, pótolt Supabase-sémákkal: PASS.
* Valódi Supabase ellen a `CI - DB` futtatja.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Rossz jelszónál a törlés nem indul el, és a próbálkozás korlátozott. | PASS | `20261225171000_account_deletion.sql` | `account_deletion_checks.sql`, `account_deletion_integration_test.dart` |
| #2 Törlés után egyetlen tábla sem hivatkozik a felhasználóra. | PASS | kaszkádolt idegen kulcsok | `account_deletion_checks.sql` |
| #3 A fiókkal nem lehet belépni, a felhasználónév újra szabad. | PASS | `delete_own_account` | `account_deletion_integration_test.dart` |
| #4 A képernyő leírja a következményeket, és megerősítést kér. | PASS | `delete_account_screen.dart` | `delete_account_test.dart` |

## 6) Lokalizáció
Új kulcsok magyarul és angolul: `delete_account_*`, `common_cancel`.

## 8) Advisory notes
* A Google Play a törléshez nyilvános webcímet is kér; ez még hiányzik, lásd `docs/core_logic/account_deletion.md`.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T15:23:10+00:00 → 2026-12-25T15:24:01+00:00 (51s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/beta/account_deletion.verify.log`
- git: `claude/beta-account-deletion@5c2799e`
- módosított fájlok (git status): 23

**git status --porcelain (preview)**

```text
M  .github/workflows/ci_db.yml
M  app/lib/l10n/app_en.arb
M  app/lib/l10n/app_hu.arb
M  app/lib/l10n/app_localizations.dart
M  app/lib/l10n/app_localizations_en.dart
M  app/lib/l10n/app_localizations_hu.dart
M  app/lib/src/app/router/app_router.dart
A  app/lib/src/features/auth/data/account_repository.dart
A  app/lib/src/features/auth/presentation/screens/delete_account_screen.dart
A  app/lib/src/features/auth/presentation/state/account_provider.dart
M  app/lib/src/features/auth/presentation/state/auth_provider.dart
M  app/lib/src/features/settings/presentation/screens/settings_screen.dart
A  app/test/integration/account_deletion_integration_test.dart
A  app/test/widget/delete_account_test.dart
A  docs/core_logic/account_deletion.md
M  docs/qa/db_checks.md
A  supabase/migrations/20261225171000_account_deletion.sql
A  supabase/sql_checks/account_deletion_checks.sql
?? canvases/beta/account_deletion.md
?? codex/codex_checklist/beta/account_deletion.md
?? codex/goals/canvases/beta/fill_canvas_account_deletion.yaml
?? codex/reports/beta/account_deletion.md
?? codex/reports/beta/account_deletion.verify.log
```

<!-- AUTO_VERIFY_END -->
