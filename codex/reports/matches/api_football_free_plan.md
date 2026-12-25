**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `api_football_free_plan`
* **Kapcsolódó canvas:** `canvases/matches/api_football_free_plan.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/matches/fill_canvas_api_football_free_plan.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/project-thread-a9lti9`
* **Fókusz terület:** Edge Function, helyi scriptek

## 2) Scope
### 2.1 Cél
* Meccsek és oddsok betöltése ingyenes kulccsal, helyi teszteléshez.

### 2.2 Nem-cél (explicit)
* Éles használat ingyenes kulccsal, eredmények, elszámolás.

## 3) Változások összefoglalója
* **Edge Function:** `free_plan_source.ts`, a kiválasztása az `index.ts`-ben, meccsenkénti odds az `api_football.ts`-ben.
* **Script:** `sync_fixtures.sh` hosszabb várakozással és 6 óránkénti ütemezéssel.

## 4) Verifikáció
* `./scripts/verify.sh --report codex/reports/matches/api_football_free_plan.md`: lásd az automatikus blokkot.
* `./scripts/check_functions.sh`: PASS, 14 teszt. Típusellenőrzés a helyi Supabase által használt Deno 2.1.4-gyel is PASS.
* A csomag korlátai 8 valódi hívással lettek kimérve.
* Próbabetöltés a helyi stacken valódi kulccsal: PASS, 7 meccs és 7 odds, 54 másodperc alatt.
* **Kimaradt:** eredménylekérés valódi kulccsal, mert még nincs lezárt meccsre szóló tipp.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 Csak engedett kérések | PASS | `supabase/functions/sync-fixtures/free_plan_source.ts` | Más napra nem kérdez, az `ids` helyett a napokból szűr. | `free_plan_source_test.ts` |
| #2 Legfeljebb 14 kérés, percenként 10 alatt | PASS | `supabase/functions/sync-fixtures/free_plan_source.ts` | 2 nap és 12 odds; hibás szerverválasznál egy ismétlés jöhet. | `free_plan_source_test.ts` |
| #3 Napi 100 alatt | PASS | `scripts/sync_fixtures.sh` | 6 óránként egy futás. | számítás: 4 × 14 = 56 |
| #4 A Pro csomag változatlan | PASS | `supabase/functions/sync-fixtures/index.ts` | Csak a `free` érték kapcsol át. | `sync_test.ts` |

## 6) Lokalizáció
Nincs új szöveg.

## 8) Advisory notes
* Távoli projektben az ütemezés 30 perces marad, ott ingyenes kulcs nem használható.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T13:50:25+00:00 → 2026-12-25T13:51:23+00:00 (58s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/matches/api_football_free_plan.verify.log`
- git: `claude/project-thread-a9lti9@3a62ecf`
- módosított fájlok (git status): 82

**git diff --stat**

```text
 .../matches/api_football_free_plan.md              |   2 +-
 codex/reports/matches/api_football_free_plan.md    |   3 +-
 .../matches/api_football_free_plan.verify.log      | 357 +++++++++++----------
 docs/setup/fixtures_sync.md                        | Unmerged
 docs/setup/fixtures_sync.md                        |  13 +-
 scripts/sync_fixtures.sh                           | Unmerged
 scripts/sync_fixtures.sh                           |  17 +-
 5 files changed, 218 insertions(+), 174 deletions(-)
```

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
M  app/lib/src/features/events/domain/events_filter.dart
M  app/lib/src/features/events/domain/user_event.dart
M  app/lib/src/features/events/presentation/screens/events_inbox_screen.dart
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
M  app/test/widget/events_inbox_filter_test.dart
M  app/test/widget/guest_routing_shells_test.dart
M  app/test/widget/matches_screen_test.dart
A  canvases/bets/ticket_settlement.md
A  canvases/bets/tickets.md
A  codex/codex_checklist/bets/ticket_settlement.md
A  codex/codex_checklist/bets/tickets.md
 M codex/codex_checklist/matches/api_football_free_plan.md
A  codex/goals/canvases/bets/fill_canvas_ticket_settlement.yaml
A  codex/goals/canvases/bets/fill_canvas_tickets.yaml
A  codex/reports/bets/ticket_settlement.md
A  codex/reports/bets/ticket_settlement.verify.log
A  codex/reports/bets/tickets.md
A  codex/reports/bets/tickets.verify.log
```

<!-- AUTO_VERIFY_END -->
