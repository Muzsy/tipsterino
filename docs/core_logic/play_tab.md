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

**A fül részei:** Rád vár (tippre váró játék, csapatmeghívás), Folyamatban, Friss eredmények, Új játék, Feladatok (a következő saját és a következő közös), Csapatom a chattel, Ranglista, Lezárt játékok (`/play/closed`).

- **Rád vár:** kihívás válasz nélkül, a gép heti fordulója és a csapatmeccs tipp nélkül, amíg tippelni lehet. A legközelebbi határidő van elöl.
- **Friss eredmény:** a végigjátszott játék a lezárása után két napig.
- **Kezdőlap:** a játékokból csak ez a kettő látszik, a blokkok a régi helyükön. Ha nincs ilyen, egyetlen ajánlat áll ott: gép, vagy ha az nem játszható, barát.
- **Barátok:** a fejlécben, a csengő mellett. A Profil oldalról eltűnik a Feladatok és a Barátok sor.
- Minden játék közös alakja a `PlayGame`. Új játékfajtát ott és a `playGamesProvider` listájában kell felvenni.
- **Lezárt játékok:** a gép heti fordulóiból csak a legutóbbi, a választott játékokból az utolsó tíz szerepel, mert a szerver ennyit ad vissza. Korábbi csapatmeccsnek csak az eredménye látszik.

## Ellenőrzés
`app/test/widget/play_screen_test.dart`, `app/test/widget/play_hub_test.dart`
