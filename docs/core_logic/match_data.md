# Meccsadatok, tabella, csapatcímerek

A meccsek részletei, a bajnokságok tabellája és góllövőlistája, valamint a csapatok címere. Az API-Footballból jönnek, a saját adatbázisunkban tároljuk őket, az app a szolgáltatót sosem éri el.

## Be- és kikapcsolás
Alapból minden ki van kapcsolva. Kikapcsolva nincs letöltés, és az appban sem látszik semmi belőle. A meglévő adat megmarad.

| `app_settings` kulcs | Mit kapcsol |
| --- | --- |
| `match_data_enabled` | meccsrészletek, tabella, góllövőlista |
| `club_crests_enabled` | címerek a rajzolt mezek helyén |

- **Ingyenes API-csomag:** a meccsadat nem érhető el rajta, a letöltés ilyenkor kihagyja (`skipped: free_plan`). A címerekhez nem kell csomag, azok nem fogyasztják a napi keretet.
- **Címerek joga:** az API csak azonosításra adja őket, jogot nem ad hozzájuk. Ezért van külön kapcsolójuk, amellyel bármikor levehetők.

## Tárolás
| Tábla | Tartalom |
| --- | --- |
| `clubs` | futballcsapat neve és címere (PNG); nem azonos a barátok csapataival (`teams`) |
| `fixture_details` | félidei eredmény, forduló, stadion, játékvezető, események, felállás, statisztika |
| `league_tables` | bajnokságonként a mostani szezon tabellája és góllövőlistája |

- A JSON-mezők alakját a `supabase/functions/sync-fixtures/match_data.ts` típusai írják le.
- Csak kódok, nevek és számok tárolódnak, megjeleníthető mondat nem, így minden felirat fordítható. Kivétel a forduló (`round`) és a tabella csoportneve: ezek az API angol szövegei.
- Az idők UTC-ben vannak, az app a készülék időzónájában mutatja őket.
- Új bajnokság a `leagues` táblába felvett sorral jön, a tabellája magától letöltődik.
- **Még nem ellenőrzött:** öngólnál az API melyik csapathoz írja az eseményt (`own_goal`). Megjelenítés előtt valódi mintán meg kell nézni.

## Letöltés
A `sync-match-data` cron feladat ötpercenként megnézi, mi esedékes, és csak akkor hívja a `sync-fixtures` függvényt.

| Feladat | Mikor esedékes |
| --- | --- |
| `details` | felállásért a kezdés előtti órában, 10 percenként; a végéért 110 perccel a kezdés után, egyre ritkábban, legfeljebb 3 napig; végül egyszer 6 óra múlva a javított statisztikáért |
| `tables` | naponta egyszer, és a bajnokság meccsnapjain óránként |
| `crests` | amíg egy csapatnak nincs címere; sikertelen letöltés után 7 nap szünet |

- Egy `details` hívás 20 meccset ad vissza, az eredményükkel együtt. Egy tabella két hívás.
- Hét bajnoksággal ez naponta nagyságrendileg 50–150 hívás a Pro csomag 7500-ából.
- Élő állás még nincs; a táblák és a letöltés erre bővíthető.

## Olvasás
Vendég is hívhatja mindet.
- `get_league_table(p_league_id)`: tabella és góllövők, vagy `null`.
- `list_club_crests()`: a címerrel rendelkező csapatok neve, azonosítója és a kép verziója. Két azonos nevű csapat kimarad.
- `club_crest(p_club_id, p_version)`: maga a kép (`Accept: image/png`). A böngésző tartósan megőrzi, új kép új verzióval jön.

## Az appban
- Bajnokság oldala: `/matches/league/<azonosító>`, a meccslista bajnokságcíméről nyílik.
- A `TeamPicture` mindenhol a címert mutatja, ha van; betöltés közben és hiba esetén a rajzolt mez látszik.

## Ellenőrzés
- `supabase/sql_checks/match_data_checks.sql`
- `supabase/functions/sync-fixtures/match_data_test.ts`
- `app/test/widget/league_test.dart`
