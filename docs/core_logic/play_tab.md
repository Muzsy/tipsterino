# Játék fül

A közös játékok egy helyen, egy koppintásra: kihívások, gép, csapat és ranglista. A menüben a Ranglista helyén áll.

| `app_settings` kulcs | Alapérték | Mit állít |
| --- | --- | --- |
| `play_tab_enabled` | 0 | 0 = ki, 1 = be, 2 = csak a tesztelőknek. Kikapcsolva a menüben a Ranglista van, a kihívások és a csapat pedig a Profil oldalról nyílik |

- Bekapcsolva a Profil oldalról eltűnik a Kihívások és a Csapatom sor, és a menü pontja is oda kerül, ahol a dolog van: kihívás és csapathír a Játékra, üzenet és barátkérés a Profilra.
- A gép és a csapat sora csak akkor látszik, ha a saját kapcsolójuk be van kapcsolva.
- A 2-es állásnál a vendég a régi menüt látja. Az 1-esnél nála is ott a fül, és belépést kér.

## A játékok központja
Kapcsoló: `play_hub_enabled`, alapból 0, 2 = csak a tesztelőknek. Csak bekapcsolt `play_tab_enabled` mellett hat.

**A fül részei:** Rád vár (tippre váró játék, csapatmeghívás), Új játék, Folyamatban, Friss eredmények, Feladatok (a következő saját és a következő közös), Csapatom a chattel, Ranglista, Lezárt játékok (`/play/closed`).

- **Rád vár:** kihívás válasz nélkül, a gép heti fordulója és a csapatmeccs tipp nélkül, amíg tippelni lehet. A legközelebbi határidő van elöl.
- **Focikvíz:** a baráti meghívás és a megkezdett kérdéssor megjelenik a Rád vár részben. A leadott kérdéssor a Folyamatban blokkban marad az eredményig.
- **Friss eredmény:** a végigjátszott játék a lezárása után két napig.
- **Szöveg (Ákos döntése, 2026-12-30):** az eredmény egy mondat, amely az ellenfelet is megnevezi („Nyertél a gép ellen!”, „Vesztettél kismuszy ellen”). Eredmény előtt „Te – Gép”, „Te – kismuszy” áll, „Te és …” sehol.
- **Kezdőlap sorrendje** (Ákos döntése, 2026-12-29): elöl, amit játszani lehet, utána az eredmények, a végén a nézegetnivaló.
  1. Profilkártya, Napi bónusz
  2. Rád vár (`HomeWaitingGames`): minden rá váró játék; kihívásból legfeljebb három, a többi a Játék fülön
  3. Napi kérdés, amíg nincs rá válasz; utána a Nyitott szelvények alá kerül
  4. Első lépések, ajánlat (`HomeGameOffer`, csak ha semmi nem vár), Feladatok, Mai meccsek
  5. Friss eredmények (`FreshResults`): játékok, legutóbbi szelvény (három napig), heti és havi összesítés
  6. Nyitott szelvények, megválaszolt napi kérdés, Barátaid tippjei (legfeljebb három), Heti ranglista
  - Széles ablakban a Mai meccsek a bal oldali oszlop. Kikapcsolt `play_hub_enabled` mellett a régi sorrend él.
- **Barátok:** a fejlécben, a csengő mellett. A Profil oldalról eltűnik a Feladatok és a Barátok sor.
- Minden játék közös alakja a `PlayGame`. Új játékfajtát ott és a `playGamesProvider` listájában kell felvenni.
- **Lezárt játékok:** a gép heti fordulóiból csak a legutóbbi, a választott játékokból az utolsó tíz szerepel, mert a szerver ennyit ad vissza. Korábbi csapatmeccsnek csak az eredménye látszik.

## A játékok központjának kinézete
Ákos döntése, 2026-12-29: vidám, rajzos oldal, nem szürke ikonok.

- **Új játék:** `NewGamePosters`, három plakát. A robot naponta mást mond (`play_robot_1`–`3`). Ha aznap már nem indítható játék, a rajz halványabb.
- **Gyors játékok:** ha van bekapcsolt gyors játék, a Tippelős játékok és a Gyors játékok külön blokkban látszanak. A játékok a Tizenegyespárbaj, a Több vagy kevesebb?, a Focikártya-csata és a Focikvíz.
- A `quick_games_catalog_enabled` kapcsoló 0 értéknél kikapcsolt, 1-nél bekapcsolt, 2-nél csak tesztelőknek elérhető. Bekapcsolt játékközpontban egy teljes szélességű, sorsolt játék és alatta legfeljebb három különböző kompakt kártya látszik. A fül új megnyitásakor új sorrend készül, a teljes listáról visszalépve a kártyák és a görgetési pozíció megmaradnak.
- Az **Összes játék** gomb a `/play/quick-games` oldalra visz. Ott az összes engedélyezett gyors játék függőlegesen görgethető rácsban van, mobilon két oszlopban.
- A négy gyors játék kezdőképernyőjén a `QuickGameOpponents` jeleníti meg a barátokat, a jelenlétüket és az indítás gombját. A többszereplős játékokban legfeljebb hét barát jelölhető ki. A párbajokban egy ellenfél választható, az indítógomb az elérhető élő vagy későbbi módot jelzi. A gép csak az ezt támogató játékokban választható.
- **Játékok:** `PlayGameTile` eredményjelző: bal oldalt a játékos, jobb oldalt az ellenfél. A kezdőlapon és a Lezárt játékoknál is ez van.
- **Feladatok:** `PitchProgress`, a labda a kapu felé gurul.
- **Csapat és eredmények:** `TeamAndResults`, rajzos csempék.
- A rajzok kinézetenként az `app/assets/looks/<név>/play/` mappában vannak, mind 164 × 136-os vásznon; a közösek az `app/assets/play/` mappában. Forrásuk a projektmappa `jatekkozpont/vidam/assets.js` fájlja.
- A szereplők a fül első megnyitásakor beugranak (`PopIn`). Kikapcsolt animációnál állnak.

## Ellenőrzés
`app/test/widget/play_screen_test.dart`, `app/test/widget/play_hub_test.dart`
