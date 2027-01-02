# Szelvény újrahasznosítása több játékmódra

## Cél
Egy tippsorral ne kelljen választani a fogadás és a párbaj között:
- A szerkesztett szelvényről (`BetSlipForm`) baráti kihívás (`Kihívok vele egy barátot`) és választott meccses „Győzd le a gépet” játék (`Győzd le a gépet ezzel`) is indítható rugalmasan (bármennyi nyitott tippel, a szelvény megmarad).
- A már leadott, nyitott szelvény oldaláról (`TicketScreen`) a még fogadható tippek egy érintéssel továbbvihetők baráti kihívásba, gép elleni játékba, vagy friss oddsokkal vissza a szelvényre (`Újra a szelvényre`).

## Határ és szabályok
- Nem igényel DB migrációt vagy új RPC-t; a meglévő `create_challenge`, `start_machine_game` és `BetSlipNotifier` logikát használja.
- `TipChooser` támogatja mind a `fromSlip`, mind a `fromTicketId` előtöltést, legfeljebb `challenge_max_matches` nyitott meccsig (több nyitott tipp esetén figyelmeztetéssel).
- Lezárt vagy már elindult meccsekből álló szelvényen az újrahasznosító kártya rejtve marad.
- Csak `teszt.tipsterino.hu`-ra kerül kiadásra; `tipsterino.hu` (éles) érintetlen.
