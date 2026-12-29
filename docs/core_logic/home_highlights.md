# Profilkártya a kezdőlapon

A kinézet képe előtt kis kártya áll: avatar, név, szint és haladás, TippCoin, alatta három változó mező. A mezők azt mutatják, ami a játékosról most a legérdekesebb. Meglévő adatokból dolgozik, újat nem tárol.

| `app_settings` kulcs | Alapérték | Mit állít |
| --- | --- | --- |
| `home_highlights_enabled` | 0 | 0 = ki, 1 = be, 2 = csak a tesztelőknek. Kikapcsolva a kezdőlap a régi: képszalag és külön egyenlegkártya |

## Mi kerül a mezőkbe: `get_home_highlights()`
Listát ad `{kind, value, other, code, id}` elemekből, fontossági sorrendben. Az app az első hármat mutatja, amelyet ismer, ezért új `kind` a régi appot nem rontja el. A szöveget és a célképernyőt az app adja (`HighlightTile`).

1. **Most történik**, egy: rád váró kihívás, csapatmeccs állása (csak ha a csapat nincs hátrányban), futó kihívás, nyitott tippek.
2. **Friss siker, 48 óráig**, egy: megnyert kihívás, csapatmeccs vagy gép elleni forduló, új jelvény, nyert szelvény.
3. **Sorozat, 2-től**, a hosszabbik: egymás utáni találatok vagy jó napi válaszok.
4. **Közel van, 70%-tól**, a közelebbi: következő szint vagy jelvény.
5. **Tartós adat**, naponta más sorrendben: legnagyobb eltalált odds, összes találat, megnyert kihívások, győzelmek a gép ellen, jelvények.
6. **Teendő**, ha kevés az adat: gép, barát meghívása vagy kihívása, tipp, feladatok.

## Szabályok
- **Csak jó vagy semleges adat jelenhet meg.** Vesztes tipp, vereség és megszakadt sorozat nem.
- A találat a `decided_tips()` szerint minden játékból számít: szelvény, kihívás, gép, csapat. Egy meccs egyszer számít; ha ugyanarra a meccsre többféle tippje volt, nem találat. Az érvénytelen meccs kimarad.
- Kikapcsolt játék adata nem jelenik meg.

## Ellenőrzés
`supabase/sql_checks/home_highlights_checks.sql`, `app/test/widget/home_card_test.dart`
