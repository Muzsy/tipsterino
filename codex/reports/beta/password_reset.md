**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `password_reset`
* **Kapcsolódó canvas:** `canvases/beta/password_reset.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/beta/fill_canvas_password_reset.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/project-thread-iib7xr`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* A felhasználó e-mailben kapott linkkel új jelszót állíthat be, és csak 18+ nyilatkozattal regisztrálhat.

### 2.2 Nem-cél (explicit)
* webes visszaállítás (8. szakasz), az ÁSZF és az adatkezelési szabályzat szövege, távoli projekt beállítása.

## 3) Változások összefoglalója
* **DB:** `consented_at`, szigorúbb regisztrációs trigger. A `profiles` táblán csak az avatar írható; eddig a felhasználónév is az volt.
* **App:** két új képernyő, közös jelszómező, közérthető belépési hibák.
* **Konfiguráció:** a két app-cím a helyi Supabase engedélyezett listáján, legalább 8 karakteres jelszó.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az összes SQL-teszt és a párhuzamossági teszt helyi PostgreSQL 16-on, pótolt Supabase-sémákkal: PASS.
* Valódi Supabase és levelező ellen a `CI - DB` futtatja.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Az elfelejtett jelszó a kéréstől az új jelszavas belépésig végigvihető. | PASS | `reset_password_screen.dart`, `password_reset_repository.dart` | `password_reset_integration_test.dart` (valódi levéllel), `password_reset_test.dart` |
| #2 A kérés nem árulja el, hogy létezik-e a cím. | PASS | `password_reset_repository.dart`, `requestLink` | `password_reset_repository_test.dart` |
| #3 Lejárt vagy használt linknél új kérhető. | PASS | `reset_password_screen.dart`, `_LinkError` | `password_reset_test.dart` |
| #4 A jelszómező alapból rejtett, és felfedhető. | PASS | `password_field.dart` | `password_reset_test.dart` |
| #5 18+ nyilatkozat, ÁSZF és adatkezelés nélkül nem jön létre fiók. | PASS | `20261225170000_registration_consents.sql` | `registration_v2_profiles_rls_trigger_checks.sql`, 3. lépés widget tesztje |
| #6 Ha a nevet közben lefoglalták, a regisztráció a 2. lépéshez tér vissza. | PASS | `signup_wizard_provider.dart`, `submitSignUp` | `signup_wizard_provider_test.dart` |

## 6) Lokalizáció
Új kulcsok magyarul és angolul: `auth_forgot_password_*`, `auth_reset_password_*`, `auth_error_*`, `auth_password_show/hide`, `auth_consent_adult_label`, `common_retry`.

## 8) Advisory notes
* Az ÁSZF és az adatkezelési szabályzat szövege még nincs meg; a jelölőnégyzetek mellé link kell majd.
* Távoli projektnél a két visszatérési címet kézzel kell felvenni.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T15:19:14+00:00 → 2026-12-25T15:20:03+00:00 (49s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/beta/password_reset.verify.log`
- git: `claude/project-thread-iib7xr@e13bd8f`
- módosított fájlok (git status): 52

**git status --porcelain (preview)**

```text
M  .github/workflows/ci_db.yml
M  app/integration_test/registration_v2_full_flow_test.dart
M  app/lib/l10n/app_en.arb
M  app/lib/l10n/app_hu.arb
M  app/lib/l10n/app_localizations.dart
M  app/lib/l10n/app_localizations_en.dart
M  app/lib/l10n/app_localizations_hu.dart
M  app/lib/src/app/router/app_router.dart
A  app/lib/src/features/auth/data/password_reset_repository.dart
A  app/lib/src/features/auth/domain/password_policy.dart
A  app/lib/src/features/auth/presentation/auth_error_text.dart
A  app/lib/src/features/auth/presentation/screens/forgot_password_screen.dart
M  app/lib/src/features/auth/presentation/screens/login_screen.dart
A  app/lib/src/features/auth/presentation/screens/reset_password_screen.dart
M  app/lib/src/features/auth/presentation/screens/sign_up_wizard_screen.dart
M  app/lib/src/features/auth/presentation/state/auth_provider.dart
A  app/lib/src/features/auth/presentation/state/password_reset_providers.dart
M  app/lib/src/features/auth/presentation/state/signup_wizard_provider.dart
A  app/lib/src/features/auth/presentation/widgets/password_field.dart
M  app/lib/src/features/auth/presentation/widgets/password_rules.dart
M  app/lib/src/features/auth/presentation/widgets/sign_up_wizard_step1.dart
M  app/lib/src/features/auth/presentation/widgets/sign_up_wizard_step3.dart
M  app/pubspec.lock
M  app/pubspec.yaml
A  app/test/integration/password_reset_integration_test.dart
M  app/test/support/live_supabase.dart
A  app/test/support/memory_auth_storage.dart
M  app/test/unit/bonus_rpc_integration_test.dart
A  app/test/unit/password_reset_repository_test.dart
M  app/test/unit/signup_wizard_provider_test.dart
M  app/test/widget/auth_signup_wizard_step3_test.dart
A  app/test/widget/password_reset_test.dart
M  docs/core_logic/authentication_flow.md
M  docs/data_model/profiles_table_doc.md
M  docs/setup/supabase_configuration.md
M  scripts/check_db_concurrency.sh
M  scripts/check_settlement.sh
M  supabase/config.toml
A  supabase/migrations/20261225170000_registration_consents.sql
M  supabase/sql_checks/app_settings_checks.sql
M  supabase/sql_checks/bonus_system_rls_cross_user_enforcement_checks.sql
M  supabase/sql_checks/bonus_system_rpc_daily_bonus_behavior_checks.sql
M  supabase/sql_checks/bonus_system_rpc_signup_bonus_behavior_checks.sql
M  supabase/sql_checks/coins_ledger_checks.sql
M  supabase/sql_checks/friends_chat_permissions_checks.sql
M  supabase/sql_checks/registration_v2_profiles_rls_trigger_checks.sql
M  supabase/sql_checks/ticket_settlement_checks.sql
M  supabase/sql_checks/tickets_checks.sql
?? canvases/beta/
?? codex/codex_checklist/beta/
?? codex/goals/canvases/beta/
?? codex/reports/beta/
```

<!-- AUTO_VERIFY_END -->
