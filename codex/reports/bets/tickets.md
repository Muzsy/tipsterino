**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `tickets`
* **Kapcsolódó canvas:** `canvases/bets/tickets.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/bets/fill_canvas_tickets.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/project-thread-uytsv7` (a #17 és #18 PR-re épül)
* **Fókusz terület:** DB | Mixed

## 2) Scope
### 2.1 Cél
* Szelvény összeállítása, biztonságos leadása és a leadott szelvények megjelenítése.

### 2.2 Nem-cél (explicit)
* Eredmények, elszámolás, értesítés, távoli adatbázis módosítása.

## 3) Változások összefoglalója
* **DB:** `20261225150000_tickets.sql`, `tickets_checks.sql`, két új párhuzamos próba.
* **App:** a `bets` feature (szelvény, leadás, lista, részletek), alsó menü, a mozgásokból nyíló szelvény.
* **Áthelyezés:** a `matchClockProvider` `clockProvider` néven a `core/time`-ba került; a mozgások képernyője az alsó menüs keretbe, mert abból nem nyitható második keret.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az összes SQL-teszt és a párhuzamossági teszt helyi PostgreSQL 16-on, pótolt Supabase-sémákkal: PASS.
* Ellenpróba: a felhasználónkénti zárolást kivéve a párhuzamossági teszt elbukik.
* `tickets_integration_test.dart` és `wallet_integration_test.dart` helyi PostgreSQL + PostgREST ellen, pótolt bejelentkezéssel: PASS.
* Valódi Supabase ellen a `CI - DB` futtatja.

## 5) DoD → Evidence Matrix
Migráció: `supabase/migrations/20261225150000_tickets.sql`. SQL-teszt: `supabase/sql_checks/tickets_checks.sql`.

| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 Hamisítás kizárva | PASS | migráció `L204`, `L303` | A felhasználó `auth.uid()`, a küldött odds csak összevetésre szolgál, ismeretlen mező hiba. | SQL-teszt, integrációs teszt |
| #2 Elutasítások | PASS | migráció `L300` | Zárolás után, friss idővel ellenőriz. | SQL-teszt |
| #3 Változott odds | PASS | `bet_slip_screen.dart:L243` | Csak elfogadás után küld újra, új kérésazonosítóval. | `bet_slip_screen_test.dart` |
| #4 Dupla küldés | PASS | migráció `L243`, `bet_slip_provider.dart:L91` | Kérésazonosító és felhasználónkénti zárolás. | párhuzamossági és integrációs teszt |
| #5 Tét és szelvény együtt | PASS | migráció `L320` | Sikertelen könyvelés a szelvényt is visszavonja. | SQL- és párhuzamossági teszt |
| #6 Képernyők, vendég | PASS | `app/lib/src/features/bets/presentation/screens/` | Belépés után a szelvényhez tér vissza. | `bet_slip_screen_test.dart` |
| #7 Határértékek | PASS | migráció `L19` | Minden határ az `app_settings` táblából; a szelvény megőrzi a leadáskorit. | SQL-teszt |

## 6) Lokalizáció
Új kulcsok magyarul és angolul: `bet_slip_*`, `bet_pick_*`, `bet_outcome_*`, `odds_change_*`, `tickets_*`, `ticket_*`, `tip_status_*`.

## 8) Advisory notes
* A nyitott szelvényeket az 5. szakaszig semmi nem zárja le.
* Kikapcsolt bajnokság meccse nem fogadható, de a rá leadott nyitott szelvény megmarad; az elszámolásnak ezt kezelnie kell.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T13:07:26+00:00 → 2026-12-25T13:08:26+00:00 (60s)
- parancs: `./scripts/check.sh`
- log: `/root/w/tipsterino/codex/reports/bets/tickets.verify.log`
- git: `claude/project-thread-uytsv7@9f22a61`
- módosított fájlok (git status): 56

**git status --porcelain (preview)**

```text
M  .github/workflows/ci_db.yml
M  app/lib/l10n/app_en.arb
M  app/lib/l10n/app_hu.arb
M  app/lib/l10n/app_localizations.dart
M  app/lib/l10n/app_localizations_en.dart
M  app/lib/l10n/app_localizations_hu.dart
M  app/lib/src/app/app.dart
M  app/lib/src/app/router/app_router.dart
M  app/lib/src/app/router/app_shell.dart
A  app/lib/src/core/time/clock_provider.dart
M  app/lib/src/features/bets/bets.dart
A  app/lib/src/features/bets/data/bet_slip_store.dart
A  app/lib/src/features/bets/data/tickets_repository.dart
M  app/lib/src/features/bets/domain/bet_pick.dart
A  app/lib/src/features/bets/domain/bet_slip.dart
A  app/lib/src/features/bets/domain/submit_result.dart
A  app/lib/src/features/bets/domain/ticket.dart
A  app/lib/src/features/bets/presentation/bet_labels.dart
A  app/lib/src/features/bets/presentation/screens/bet_slip_screen.dart
M  app/lib/src/features/bets/presentation/screens/bets_screen.dart
A  app/lib/src/features/bets/presentation/screens/ticket_screen.dart
M  app/lib/src/features/bets/presentation/state/bet_slip_provider.dart
A  app/lib/src/features/bets/presentation/state/ticket_submission_provider.dart
A  app/lib/src/features/bets/presentation/state/tickets_providers.dart
A  app/lib/src/features/bets/presentation/widgets/bet_pick_tile.dart
M  app/lib/src/features/bets/presentation/widgets/bet_slip_bar.dart
A  app/lib/src/features/bets/presentation/widgets/label_value_row.dart
A  app/lib/src/features/bets/presentation/widgets/message_view.dart
A  app/lib/src/features/bets/presentation/widgets/odds_change_dialog.dart
A  app/lib/src/features/bets/presentation/widgets/stake_field.dart
A  app/lib/src/features/bets/presentation/widgets/ticket_card.dart
M  app/lib/src/features/matches/presentation/screens/matches_screen.dart
M  app/lib/src/features/matches/presentation/state/matches_providers.dart
M  app/lib/src/features/matches/presentation/widgets/match_card.dart
M  app/lib/src/features/profile/presentation/screens/profile_screen.dart
M  app/lib/src/features/settings/presentation/screens/settings_screen.dart
M  app/lib/src/features/wallet/data/wallet_repository.dart
M  app/lib/src/features/wallet/domain/coin_transaction.dart
M  app/lib/src/features/wallet/presentation/screens/coin_transactions_screen.dart
A  app/test/integration/tickets_integration_test.dart
A  app/test/support/fake_tickets_repository.dart
A  app/test/unit/bet_slip_test.dart
A  app/test/widget/bet_slip_screen_test.dart
M  app/test/widget/guest_routing_shells_test.dart
M  app/test/widget/matches_screen_test.dart
A  canvases/bets/tickets.md
A  codex/codex_checklist/bets/tickets.md
M  docs/data_model/coins_ledger_table_doc.md
M  docs/data_model/fixtures_and_odds_table_doc.md
A  docs/data_model/tickets_table_doc.md
M  docs/qa/db_checks.md
M  scripts/check_db_concurrency.sh
A  supabase/migrations/20261225150000_tickets.sql
A  supabase/sql_checks/tickets_checks.sql
?? codex/goals/canvases/bets/
?? codex/reports/bets/
```

<!-- AUTO_VERIFY_END -->
