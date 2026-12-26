# Feladatok és XP képernyője

## 🎯 Funkció
A napi és heti feladatok, az XP és a szint megjelennek az appban.

Nem cél: jelvények, csapatfeladatok, XP elköltése.

## 🧠 Fejlesztési részletek
* Új képernyő: Feladatok (`/tasks`), a Kezdőlap füléhez tartozik. Bejelentkezés kell hozzá.
* Fent a szint, az XP és a következő szintig hiányzó XP, alatta a mai és a heti feladatok haladással, jutalommal és hátralévő idővel.
* Főoldal: a soron következő feladat, vagy az, hogy minden kész.
* Profil: a szint a saját és a más játékos profilján, ha a statisztikája látható; a saját profilról a Feladatok is nyílik.
* A feladatok szövege a szerverről jön, ezért új feladathoz nem kell új appverzió.
* A szabályok és a válasz: `docs/core_logic/xp_and_tasks.md`.

## 🧪 Tesztállapot (DoD)
- [ ] #1 Szint, XP, feladatok
- [ ] #2 Üres és hibás állapot
- [ ] #3 Főoldali blokk
- [ ] #4 Vendég belépést kap
- [ ] #5 Szint a profilokon

## 🌍 Lokalizáció
Új kulcsok magyarul és angolul: `tasks_*`.
