# Szelvény összeállítása és leadása

## 🎯 Funkció
A felhasználó a kiválasztott tippekből egy téttel szelvényt ad le, és látja a leadott szelvényeit.

Nem cél: eredmények, elszámolás és értesítés (5. szakasz), távoli adatbázis módosítása.

## 🧠 Fejlesztési részletek
### Megoldás
- `tickets` és `ticket_tips` tábla, kliens felől zárva; leadás a `submit_ticket()`, olvasás a `list_tickets()` és a `get_ticket()` függvénnyel.
- Szelvény képernyő (`/matches/slip`), „Szelvényeim” (`/bets`), szelvény részletei (`/bets/:ticketId`).
- A félkész szelvény a készüléken marad meg, kijelentkezéskor törlődik.
- Megszakadt leadásnál a szelvény zárolva marad, és az app ugyanazzal a kérésazonosítóval kérdez újra.
- Végleges alsó menü: Kezdőlap, Meccsek, Szelvényeim, Profil. A beállítások a profilból nyílnak, a fórum a 7. szakaszig nincs a menüben.

### Kockázat / rollback
Az új táblák és függvények új migrációval vehetők ki; leadott szelvény után a tétek visszatérítése is kell. A nyitott szelvényeket az 5. szakaszig semmi nem zárja le.

### DoD
- [ ] #1 A felhasználó a bejelentkezésből, az odds a szerver táblájából jön; hamisított odds, eredmény vagy más név elbukik.
- [ ] #2 Elutasítás lezárt meccsnél, elavult oddsnál, kevés egyenlegnél és azonos meccsre adott két tippnél.
- [ ] #3 Változott oddsnál csak újbóli jóváhagyás után jön létre szelvény.
- [ ] #4 Dupla küldésből egy szelvény és egy levonás lesz.
- [ ] #5 A tét levonása és a szelvény együtt jön létre; párhuzamos leadás sem viszi nulla alá az egyenleget.
- [ ] #6 Szelvényösszeállító és „Szelvényeim” képernyő, vendégnek belépéssel a leadáskor.
- [ ] #7 A határértékek a szerverről jönnek, a leadott szelvény a leadáskoriakat őrzi.

## 🧪 Tesztállapot
SQL-teszt, párhuzamossági teszt, unit- és widget tesztek, élő teszt a `CI - DB`-ben.

## 🌍 Lokalizáció
Új kulcsok: `bet_slip_*`, `bet_pick_*`, `bet_outcome_*`, `odds_change_*`, `tickets_*`, `ticket_*`, `tip_status_*` (EN + HU).

## 📎 Kapcsolódások
- `docs/data_model/tickets_table_doc.md`
