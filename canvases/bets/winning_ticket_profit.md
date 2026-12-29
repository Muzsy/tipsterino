# A nyertes szelvény mindig hozzon nyereséget

## 🎯 Funkció
A nyeremény lefelé kerekül, ezért 10 TippCoin 1,08-as oddson nyerve is csak a tétet adta vissza. A nyertes szelvény hozzon legalább 1 TippCoin nyereséget, de ezt ne lehessen kis tétekkel kihasználni.

Nem cél: a felfelé kerekítés, és a már leadott szelvények módosítása.

## 🧠 Fejlesztési részletek
### Megoldás
- A szelvény csak akkora téttel adható le, amellyel a lefelé kerekített nyeremény legalább 1-gyel több a tétnél. Így senki nem kap az oddsnál jobb kifizetést.
- Leadás után érvénytelen tipp csökkentheti az oddsot. Ilyenkor a kifizetés a tét + 1; ezt a játékos nem tudja előidézni.
- A visszautasítás a meglévő `stake_out_of_range`, magasabb `min` értékkel, így a régi app is kiírja.

### Kockázat / rollback
Visszavonás: új migráció az előző függvényekkel.

### DoD
- [ ] #1 Olyan szelvény nem adható le, amely a kerekítés miatt nyerve sem hozna nyereséget; a szerver megmondja a legkisebb tétet.
- [ ] #2 Ha érvénytelen tipp csökkenti az oddsot, a nyertes szelvény a tétet és 1 TippCoint kap; a korábban leadott szelvények elszámolása nem változik.
- [ ] #3 Az app mutatja a szükséges legkisebb tétet, magyarul és angolul.
- [ ] #4 A korábbi appváltozat is érthető üzenetet ad.

## 🧪 Tesztállapot
- `supabase/sql_checks/tickets_checks.sql`, `ticket_settlement_checks.sql`
- `app/test/unit/bet_slip_test.dart`, `app/test/widget/bet_slip_screen_test.dart`

## 🌍 Lokalizáció
`bet_slip_stake_no_profit`, `bet_slip_odds_too_low`

## 📎 Kapcsolódások
- `docs/data_model/tickets_table_doc.md`
- `docs/core_logic/ticket_settlement.md`
