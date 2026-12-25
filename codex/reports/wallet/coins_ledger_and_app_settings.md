**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `coins_ledger_and_app_settings`
* **Kapcsolódó canvas:** `canvases/wallet/coins_ledger_and_app_settings.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/wallet/fill_canvas_coins_ledger_and_app_settings.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/project-thread-wvg4og`
* **Fókusz terület:** DB | Mixed

## 2) Scope
### 2.1 Cél
* Főkönyv minden TippCoin-mozgásnak, szerveren módosítható összegek és határok, egyenleg és mozgáslista az appban.

### 2.2 Nem-cél (explicit)
* Szelvény, kifizetés, admin képernyő, távoli adatbázis módosítása.

## 3) Változások összefoglalója
* **DB:** `20261225130000_app_settings.sql`, `20261225131000_coins_ledger.sql`, két új SQL-teszt, `check_db_concurrency.sh`.
* **App:** új `wallet` feature, `core/settings/app_settings.dart`, a napi bónusz kártya, a főoldal, a profil és az eseménylista.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* SQL- és párhuzamossági tesztek helyi PostgreSQL 16-on, pótolt `auth` sémával: PASS.
* Frissítési próba: 150-es meglévő egyenlegből 150-es nyitó tétel lett, 0-s egyenlegből nem lett tétel.
* Ellenpróba: a sorzárolást kivéve a párhuzamossági teszt elbukik (10 tét ment át 6 helyett).
* Valódi Supabase ellen a `CI - DB` futtatja a teszteket.

## 5) DoD → Evidence Matrix
A főkönyv migrációja: `supabase/migrations/20261225131000_coins_ledger.sql`.

| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 Kliensről csak olvasható | PASS | migráció `L35`, `L38` | Csak SELECT, saját sorokra. | SQL-teszt, integrációs teszt |
| #2 Egyetlen író | PASS | migráció `L127` | Sor és egyenleg egy tranzakcióban; commitkor egyezés-ellenőrzés. | SQL-teszt |
| #3 Nincs kettős könyvelés | PASS | migráció `L28` | Egyedi hármas, ismétléskor `posted = false`. | SQL-teszt, párhuzamossági teszt |
| #4 Bónuszok és nyitó tétel | PASS | migráció `L45`, `L227` | A két RPC a közös függvényt hívja. | SQL-teszt, frissítési próba |
| #5 Egyenleg és mozgáslista | PASS | `balance_card.dart`, `coin_transactions_screen.dart` | Főoldal, profil, húszas lapozás. | widget tesztek |
| #6 Párhuzamos egyezés | PASS | `scripts/check_db_concurrency.sh` | 10 párhuzamos bónusz, tét és nyeremény. | `check_db.sh` |
| #7 Beállítások | PASS | `supabase/migrations/20261225130000_app_settings.sql` | Határok, összefüggések, napló. | SQL-teszt |

## 6) Lokalizáció
Új EN + HU kulcsok: `wallet_*`, `event_adjustment_title`, `event_adjustment_body`, `daily_bonus_body_available_amount`. A `daily_bonus_body_claimed` időpontot is kap.

## 8) Advisory notes
* A kezelőfelületről végzett módosítás naplójában `postgres` szerepel, nem a módosító neve.
* Aki korábban 0 összegű regisztrációs bónuszt kapott, nem kapja meg utólag az 500-at.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T12:42:29+00:00 → 2026-12-25T12:42:57+00:00 (28s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/wallet/coins_ledger_and_app_settings.verify.log`
- git: `claude/project-thread-wvg4og@bda495b`
- módosított fájlok (git status): 36

**git diff --stat**

```text
 .github/workflows/ci_db.yml                        |   3 +
 app/lib/l10n/app_en.arb                            |  21 +++-
 app/lib/l10n/app_hu.arb                            |  21 +++-
 app/lib/l10n/app_localizations.dart                | 118 ++++++++++++++++++++-
 app/lib/l10n/app_localizations_en.dart             |  69 +++++++++++-
 app/lib/l10n/app_localizations_hu.dart             |  69 +++++++++++-
 app/lib/src/app/router/app_router.dart             |   7 ++
 .../auth/presentation/state/auth_provider.dart     |   7 ++
 .../src/features/events/domain/events_filter.dart  |   3 +-
 .../presentation/screens/events_inbox_screen.dart  |  12 +++
 .../home/presentation/screens/home_screen.dart     |  24 +++--
 .../presentation/screens/profile_screen.dart       |   6 ++
 .../application/daily_bonus_claim_provider.dart    |  32 +++++-
 .../src/features/rewards/data/daily_bonus_rpc.dart |  32 ++++++
 .../rewards/presentation/daily_bonus_tile.dart     |  22 +++-
 app/lib/src/features/rewards/rewards.dart          |   1 +
 app/test/widget/daily_bonus_tile_test.dart         |  19 +++-
 app/test/widget/events_inbox_filter_test.dart      |  30 ++++++
 docs/core_logic/bonus_system.md                    |  14 +--
 docs/core_logic/daily_bonus.md                     |  10 +-
 docs/data_model/reward_definitions_table_doc.md    |   8 +-
 docs/data_model/user_stats_table_doc.md            |   6 +-
 docs/qa/db_checks.md                               |   7 +-
 docs/screens/events_inbox_screen.md                |   2 +-
 24 files changed, 501 insertions(+), 42 deletions(-)
```

**git status --porcelain (preview)**

```text
 M .github/workflows/ci_db.yml
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/app/router/app_router.dart
 M app/lib/src/features/auth/presentation/state/auth_provider.dart
 M app/lib/src/features/events/domain/events_filter.dart
 M app/lib/src/features/events/presentation/screens/events_inbox_screen.dart
 M app/lib/src/features/home/presentation/screens/home_screen.dart
 M app/lib/src/features/profile/presentation/screens/profile_screen.dart
 M app/lib/src/features/rewards/application/daily_bonus_claim_provider.dart
 M app/lib/src/features/rewards/data/daily_bonus_rpc.dart
 M app/lib/src/features/rewards/presentation/daily_bonus_tile.dart
 M app/lib/src/features/rewards/rewards.dart
 M app/test/widget/daily_bonus_tile_test.dart
 M app/test/widget/events_inbox_filter_test.dart
 M docs/core_logic/bonus_system.md
 M docs/core_logic/daily_bonus.md
 M docs/data_model/reward_definitions_table_doc.md
 M docs/data_model/user_stats_table_doc.md
 M docs/qa/db_checks.md
 M docs/screens/events_inbox_screen.md
?? app/lib/src/core/settings/
?? app/lib/src/features/wallet/
?? app/test/integration/wallet_integration_test.dart
?? app/test/support/fake_wallet_repository.dart
?? app/test/unit/wallet_test.dart
?? app/test/widget/wallet_screens_test.dart
?? canvases/wallet/
?? codex/codex_checklist/wallet/
?? codex/goals/canvases/wallet/
?? codex/reports/wallet/
?? docs/data_model/app_settings_table_doc.md
?? docs/data_model/coins_ledger_table_doc.md
```

<!-- AUTO_VERIFY_END -->
