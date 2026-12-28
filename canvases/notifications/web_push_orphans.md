# Árva értesítési feliratkozások

## 🎯 Funkció
Az iPhone-on törölt, majd újra kitett oldal régi feliratkozása a szerveren maradt. Magától tűnjön el.

## 🧠 Fejlesztési részletek
A böngésző minden megnyitáskor jelzi, hogy él. Amelyik 30 napja néma, miközben ugyanaz a játékos egy másikat használ, törlődik; megnyitáskor visszakerül. A mostani árva sort a migráció egyszer törli. Leírás: `docs/core_logic/push.md`.

### Kockázat / rollback
Új adat (nap pontosságú utolsó megnyitás), ezért a tájékoztató is bővül; csak Ákos jóváhagyása után olvasztható be. A régi `check_push_subscription()` megmarad a nyitva lévő régi oldalaknak és a visszaállításnak.

### DoD
- [ ] #1 A 30 napja néma böngésző törlődik, ha a játékos másikat használ.
- [ ] #2 Minden használt készülék megmarad, a tévesen törölt visszakerül, külön kérdés nélkül.
- [ ] #3 Más felhasználó feliratkozását nem érinti és nem veszi át.
- [ ] #4 A tájékoztató leírja az új adatot.

## 🧪 Tesztállapot
SQL-ellenőrzés, widgettesztek.

## 🌍 Lokalizáció
Nincs új kulcs.

## 📎 Kapcsolódások
- `docs/core_logic/push.md`
