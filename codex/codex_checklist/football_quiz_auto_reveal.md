# Focikvíz 4 mp-es automatikus léptetés – ellenőrzőlista

## Dry Run

- [x] A `MoreLessLayout` elrendezés és a 4 másodperces időzítő viselkedése ellenőrizve.
- [x] A megoldáskártya a válaszlehetőségek felett, helyben váltja a kérdéskártyát, gomb és görgetés nélkül.
- [x] A végeredményképernyőről kikerült a kérdésvisszanézés blokk.

## DoD

- [x] A kérdés és a 4 mp-es megoldáskártya görgetés nélkül elfér a válaszlehetőségek felett, és automatikusan lép tovább.
- [x] Az eredményképernyőn nincs kérdésvisszanézés, csak a többi gyors játék elemei.
- [x] Teljes repo gate (`verify.sh`), GitHub CI és tesztoldali mobil ellenőrzés átment.
