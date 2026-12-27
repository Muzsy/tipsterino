# Napi kérdés és új feladatok

## 🎯 Funkció
Naponta egy kérdés egy aznapi meccsről. Egy koppintás a válasz, a helyes válasz XP-t ér, az egymást követő helyes válaszok sorozatot adnak. Négy új heti feladat a meccsadatokra és a napi kérdésre.

Nem cél: jelvények, tét, TippCoin-jutalom, értesítés.

## 🧠 Fejlesztési részletek
A szabályok: `docs/core_logic/daily_question.md`, `docs/core_logic/xp_and_tasks.md`. A kapcsoló (`daily_question_enabled`) alapból 0.

### Kockázat / rollback
Új adat a felhasználóról (válaszok), ezért bekapcsolás előtt az adatkezelési tájékoztatót bővíteni kell. Visszaállítás: a kapcsoló 0-ra állítása.

### DoD
- [ ] #1 Kikapcsolva nincs kérdés, és a feladatai sem kerülnek sorra.
- [ ] #2 Naponta legfeljebb egy kérdés készül, és csak olyan, amelyre a meccs választ ad.
- [ ] #3 A kezdés után nem lehet válaszolni, a helyes válasz egyszer ér XP-t.
- [ ] #4 A sorozatot csak hibás válasz szakítja meg, és a privát profilé nem látszik.
- [ ] #5 Az új feladatok csak a feltételnek megfelelő meccset számolják.

## 🧪 Tesztállapot
`supabase/sql_checks/daily_question_checks.sql`, `supabase/sql_checks/xp_and_tasks_checks.sql`, `app/test/widget/daily_question_test.dart`

## 🌍 Lokalizáció
`question_…` kulcsok magyarul és angolul; a szerver csak a kérdés kódját küldi.

## 📎 Kapcsolódások
- `canvases/game/match_page.md`, `canvases/game/xp_and_tasks_server.md`
