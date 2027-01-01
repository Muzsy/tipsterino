# Focikvíz

Ötkérdéses, egyszemélyes gyors játék a tesztoldalra, HU/EN kérdésbankkal és adminisztrátori kötegelt feltöltéssel. A párbaj, időlimit és az éles bekapcsolás külön feladat.

Meglévő minták: `new_game_posters.dart`, `ScenePoster`, `ScenePanel`, `app_router.dart`, `AdminScreen`, `app_settings` és a Supabase repository réteg.

## Elfogadás

- [ ] A kapcsolható, kétnyelvű Focikvíz a Gyors játékokból indul és a meglévő témákhoz igazodik.
- [ ] Öt kérdés, négy opció, válasz utáni magyarázat és eredmény. Új körben az új kérdések kerülnek előre.
- [ ] Az admin kétnyelvű csomagot tölthet be atomikusan, stabil azonosítóval módosíthat vagy visszavonhat. A körök mentett kérdései változatlanok.
- [ ] A helyes válasz szerveroldalon marad a tippig. A kapcsoló alapból kikapcsolt, és támogatja a tesztelőket.
- [ ] A tesztoldalra történő kiadás és ellenőrzés megtörtént.

Visszaállítás: a tesztkapcsoló kikapcsolása. A DB-migráció additív.
