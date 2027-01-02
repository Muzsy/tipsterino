# A Focikvíz kérdésbankjának letöltése

- [ ] Az Admin → Focikvíz fülről letölthető egy UTF-8 JSON-fájl a teljes kérdésbankkal.
- [ ] Az aktív és visszavont kérdések, a HU/EN változatok és az évjárat az importtal azonos mezőkben szerepelnek. Az export nem tartalmaz játékosadatot.
- [ ] A szerver kizárólag érvényes adminisztrátori fióknak adja át a kérdésbankot.
- [ ] A tesztoldalon a gombból a fájl ténylegesen letölthető és a visszaimport ellenőrzött.

Érintett minta: `FootballQuizImportTab`, `FootballQuizRepository`, a két ARB és a privát kérdésbank. A játékosfelület és az import határai kívül esnek ezen a feladaton. Visszaállítás: a teszt webes kiadásának visszaállítása, az additív RPC megmaradhat.
