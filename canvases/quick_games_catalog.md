# A Gyors játékok előnézete és teljes listája

- [ ] A Játék fülön egy széles kiemelt játék és legfeljebb három kisebb csempe látható, oldalirányú görgetés nélkül.
- [ ] Új fülmegnyitásnál a bekapcsolt játékok közül sorsolunk ismétlés nélkül. A Játék fül ugyanazon megnyitása alatt a sorrend stabil.
- [ ] Az Összes játék gomb a külön, függőlegesen görgethető Gyors játékok oldalra visz. Visszalépéskor a lista alatti eredeti Játék fül megmarad.
- [ ] A témaelvű rajzok, HU/EN feliratok és egyedi játékútvonalak működnek. A funkciót kapcsoló védi.
- [ ] A változtatás bekapcsolva és ellenőrizve a tesztoldalon.

Meglévő minta: `PlayHub`, `NewGamePosters`, `ScenePoster`, `CardGrid`, `MenuPage` és a központi router. Új játékszabályok vagy szűrők kívül esnek ezen a feladaton. Visszaállítás: a `quick_games_catalog_enabled` kapcsoló 0-ra állítása.
