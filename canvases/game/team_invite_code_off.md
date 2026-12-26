# Kikapcsolt csapatoknál ne kérjen meghívókódot

## 🎯 Funkció
Kikapcsolt csapatoknál az app egyetlen csapatfüggvényt se hívjon a szerveren.

Nem cél: Szerveroldali változás, új képernyő.

## 🧠 Fejlesztési részletek
- A `/team/invite` közvetlen megnyitásakor a kód a beállítások betöltődése előtt indult el, és a szerver `teams_disabled` hibát adott.

### Kockázat / rollback
A meghívó oldala bekapcsolt csapatoknál a beállítások betöltődése után kéri a kódot. Visszaállítás: a commit visszavonása.

### DoD
- [ ] #1 Kikapcsolva a meghívó oldala nem kér kódot.

## 🧪 Tesztállapot
`app/test/widget/teams_test.dart`

## 🌍 Lokalizáció
Nincs új szöveg.

## 📎 Kapcsolódások
- `docs/core_logic/teams.md`
