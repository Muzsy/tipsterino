# Szelvény újrahasznosítása – ellenőrzőlista

## Dry Run

- [x] `BetSlipNotifier.addPicks` hozzáadva (meglévő tippek megtartása + összefésülés `maxPicks`-ig, vissza `/matches`-ra).
- [x] `TipChooser` támogatja a `fromTicketId` és `fromSlip` előtöltést `challenge_max_matches` korláttal és figyelmeztetéssel.
- [x] `BetSlipForm` rugalmasan mutatja a baráti kihívás és gép elleni gombokat, a szelvény megmarad.
- [x] `TicketScreen` nyitott, még fogadható meccseket tartalmazó szelvényen mutatja a kihívás / gép ellen / újra a szelvényre kártyát.
- [x] `NewMachineGameScreen` napi limit ellenőrzéssel és `from`/`ticket` paraméterekkel bekötve.
- [x] Magyar és angol lokalizáció (`app_hu.arb`, `app_en.arb`) generálva.

## DoD

- [x] Widget tesztek (`ticket_reuse_test.dart`, `challenges_test.dart`, `bet_slip_screen_test.dart`, `machine_test.dart`) zöldek.
- [x] Teljes repo gate (`./scripts/verify.sh --report codex/reports/ticket_reuse_actions.md`) átmegy (884/884).
- [x] GitHub `CI` (`53334417756`) és `CI - DB` (`53334417691`) workflow zöld.
- [x] `teszt.tipsterino.hu` kiadva (`20270102T192136Z-1f3c9aa`) és élő Playwright teszttel ellenőrizve (`390×790` + `1280×760`, 0 konzolhiba/overflow).
