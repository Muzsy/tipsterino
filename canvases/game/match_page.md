# Meccs oldala és a hiányzók

## 🎯 Funkció
Egy meccs saját oldala: kezdés előtt odds, tabellahely, forma és hiányzók, utána eredmény, események, felállás és statisztika.

Nem cél: élő állás, a játékosok egyéni adatai.

## 🧠 Fejlesztési részletek
A szabályok: `docs/core_logic/match_data.md`. A `match_data_enabled` kapcsoló mögött van, amely alapból 0. A `match_data` feladatra épül.

### Kockázat / rollback
A hiányzók letöltése naponta néhány tucat API-hívás. A sérülés oka egészségügyi adat, ezért nem tároljuk. Visszaállítás: a kapcsoló 0-ra állítása.

### DoD
- [ ] #1 Kikapcsolva nincs letöltés, és egyetlen kártya sem nyitja meg a meccs oldalát.
- [ ] #2 A hiányzókat csak esedékes meccsre kéri, és a felépült játékos eltűnik a listából.
- [ ] #3 A sérülés oka nem kerül az adatbázisba.
- [ ] #4 Az öngól annál a csapatnál látszik, amelyiknek a gólt számolják.
- [ ] #5 Bekapcsolva vendég is látja az oldalt, és csak az ismert részek látszanak.

## 🧪 Tesztállapot
`supabase/sql_checks/match_page_checks.sql`, `supabase/functions/sync-fixtures/match_data_test.ts`, `app/test/widget/match_page_test.dart`

## 🌍 Lokalizáció
`match_…` kulcsok magyarul és angolul. A szerver csak kódot, nevet és számot ad; az idő a készülék időzónájában látszik.

## 📎 Kapcsolódások
- `canvases/game/match_data.md`
