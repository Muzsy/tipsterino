# Szelvények elszámolása és kifizetése

## 🎯 Funkció
A leadott szelvények a meccsek eredménye alapján maguktól lezárulnak, a nyeremény vagy a visszajáró tét jóváíródik, és a felhasználó értesítést kap.

Nem cél: push értesítés, admin képernyő, távoli adatbázis módosítása.

## 🧠 Fejlesztési részletek
### Megoldás
- Az eredményeket a meglévő `sync-fixtures` Edge Function tölti le, új feladattal; az elszámolás ettől független adatbázis-függvény.
- Részletes szabályok és állapotlista: `docs/core_logic/ticket_settlement.md`.
- Az appban a tippek alatt a végeredmény, az értesítések között „Szelvények” szűrő a „Kihívások” helyén.

### Kockázat / rollback
A három cron feladat leállításával az elszámolás megáll, a szelvények nyitva maradnak. A kifizetett szelvény csak kézi javítással állítható vissza.

### DoD
- [ ] #1 A tippek, a szelvény, a kifizetés és az értesítés együtt zárul le; ismételt vagy párhuzamos futás egyszer fizet.
- [ ] #2 Nyert, vesztett, részben érvénytelen és csupa érvénytelen szelvény helyesen zárul.
- [ ] #3 Elmaradt, félbeszakadt, elhalasztott és pályán kívül eldöntött meccs kezelése, 48 órás várakozással.
- [ ] #4 Hosszabbításos meccsnél a rendes játékidő eredménye számít.
- [ ] #5 A kifizetés megegyezik a szelvényen látható nyereménnyel.
- [ ] #6 Minden lezárásról egy értesítés megy, amelyből a szelvény nyílik; a tippeknél látszik a végeredmény.
- [ ] #7 Riasztás készül, ha egy tipp a meccs után is nyitva marad.
- [ ] #8 Próbaszelvény a leadástól a kifizetésig emberi beavatkozás nélkül végigmegy.

## 🧪 Tesztállapot
SQL-teszt, párhuzamossági teszt, Deno-tesztek, widget tesztek, teljes út a `CI - DB`-ben.

## 🌍 Lokalizáció
Új kulcsok: `event_ticket_*`, `eventsFilterTickets`, `ticket_tip_result` (EN + HU). Törölt kulcs: `eventsFilterChallenges`.

## 📎 Kapcsolódások
- `docs/core_logic/ticket_settlement.md`
