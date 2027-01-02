# Focikvíz párbaj-élmény – ellenőrzőlista

## Dry Run

- [x] A többi gyors játék (`MoreLessBoard`, `MoreLessEnd`, `MoreLessBreak`, `MoreLessNotice`, `PenaltyFigures`) szerkezete és widgetjei átvizsgálva.
- [x] A canvas és a goal felsorolja az összes érintett adatbázis-, Flutter-, lokalizációs és dokumentációs fájlt.
- [x] A szerver csak megválaszolt kérdésekhez ad `turns` visszajelzést gép ellen, a meglévő baráti kihívás szerződés változatlan.

## DoD

- [x] Élő eredményjelző (`FootballQuizBoard`) és kérdésenkénti azonnali visszajelzés (gép tippjével és magyarázattal).
- [x] Hirtelen halál átvezető képernyő és ünnepélyes `FootballQuizEnd` (figurák/dobogó, konfetti, XP, TippDuck, Visszavágó, összecsukható visszanézés).
- [x] Teljes repo gate (`verify.sh`), GitHub CI és tesztoldali mobil ellenőrzés átment.
