# Ranglista képernyője

## 🎯 Funkció
A heti, havi és összesített ranglista megjelenik az appban, mindenkire vagy csak a barátokra, és a főoldalon is látszik a heti élmezőny.

Nem cél: csapatranglista, jutalom a helyezésért.

## 🧠 Fejlesztési részletek
* Új menüpont: Ranglista (`/leaderboard`). Vendég is megnyithatja, barátok szerinti szűkítés nélkül.
* A saját sor kiemelt; ha nincs a listában, alatta külön látszik, és kiírja, hány szelvény hiányzik a helyezéshez.
* Főoldal: a hét első három helyezettje és a saját sor. Amíg senkinek nincs helyezése, a blokk nem látszik.
* Sorra koppintva a játékos profilja nyílik meg.
* A „Szelvényeim” menüpont neve „Szelvények”, mert öt menüponttal kis telefonon nem fért ki.
* A szabályok és a válasz: `docs/core_logic/leaderboard.md`.

## 🧪 Tesztállapot (DoD)
- [ ] #1 Időszak és kör választható
- [ ] #2 Saját sor és hiányzó szelvények
- [ ] #3 Vendég is látja
- [ ] #4 Főoldali blokk
- [ ] #5 Üres és hibás állapot

## 🌍 Lokalizáció
Új kulcsok magyarul és angolul: `leaderboard*`, `home_leaderboard*`.
