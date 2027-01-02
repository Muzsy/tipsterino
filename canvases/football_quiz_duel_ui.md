# Focikvíz párbaj-élmény a többi gyors játék mintájára

A Focikvíz játékmenete és eredményképernyője a Több vagy kevesebb?, a Focikártya-csata és a Tizenegyespárbaj egységes felépítését követi:

- **Élő eredményjelző (`FootballQuizBoard`):** felül a játékos és az ellenfél (vagy a barátok) avatárja, kérdésenkénti pipa/X jelzések és élő állás (`2–1`).
- **Kérdésenkénti azonnali visszajelzés (gép ellen):** minden megválaszolt kérdés után azonnal megmutatja a helyes választ, a játékos és a gép tippjét, valamint a magyarázatot; a pontszám élőben frissül, majd egy koppintással lép tovább a következő kérdésre. Megválaszolatlan kérdés megoldása soha nem kerül ki a szerverről.
- **Hirtelen halál szünetképernyő:** döntetlennél az 5. kérdés után képes átvezető (`PenaltyFigures` + nagy állás + `Mehet a ráadás` gomb), utána jönnek a ráadáskérdések.
- **Ünnepélyes eredményképernyő (`FootballQuizEnd`):** `PenaltyFigures` + `MoreLessFigure` pózok (3+ főnél dobogó és `RankingRow`), nagy állás, konfetti (`PaperRain`) győzelemnél, XP-kártya, TippDuck jutalom, `Visszavágó` és `Másik ellenfél` gombok; a kérdések visszanézése alul, összecsukott blokkban érhető el.
- **Meghívás, várakozás, lejárat:** `MoreLessNotice` + `PenaltyFigures` keretben, a többi gyors játékkal azonos megjelenéssel.
