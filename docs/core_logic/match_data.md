# Meccsadatok, tabella, csapatcímerek

A meccsek részletei, a bajnokságok tabellája és góllövőlistája, valamint a csapatok címere. Az API-Footballból jönnek, a saját adatbázisunkban tároljuk őket, az app a szolgáltatót sosem éri el.

## Be- és kikapcsolás
Alapból minden ki van kapcsolva. Kikapcsolva nincs letöltés, és az appban sem látszik semmi belőle; a közvetlenül megnyitott cím a meccslistára visz (`FeatureGate`). A meglévő adat megmarad.

| `app_settings` kulcs | Mit kapcsol |
| --- | --- |
| `match_data_enabled` | meccs oldala, hiányzók, tabella, góllövőlista |
| `club_crests_enabled` | címerek a rajzolt mezek helyén |

- **Ingyenes API-csomag:** a meccsadat nem érhető el rajta, a letöltés ilyenkor kihagyja (`skipped: free_plan`). A címerekhez nem kell csomag, azok nem fogyasztják a napi keretet.
- **Címerek joga:** az API csak azonosításra adja őket, jogot nem ad hozzájuk. Ezért van külön kapcsolójuk, amellyel bármikor levehetők.

## Tárolás
| Tábla | Tartalom |
| --- | --- |
| `clubs` | futballcsapat neve és címere (PNG); nem azonos a barátok csapataival (`teams`) |
| `fixture_details` | félidei eredmény, forduló, stadion, játékvezető, események, felállás, statisztika |
| `fixture_absences` | a meccsről hiányzó, kérdéses vagy eltiltott játékosok |
| `league_tables` | bajnokságonként a mostani szezon tabellája és góllövőlistája, a hazai és az idegenbeli gólokkal és győzelmekkel |
| `previous_league_tables` | ugyanez az előző szezonról, a „Több vagy kevesebb?” és a Focikártya-csata játékhoz (`docs/core_logic/more_less.md`, `docs/core_logic/card_battle.md`) |

- A JSON-mezők alakját a `supabase/functions/sync-fixtures/match_data.ts` típusai írják le.
- Csak kódok, nevek és számok tárolódnak, megjeleníthető mondat nem, így minden felirat fordítható. Kivétel a forduló (`round`) és a tabella csoportneve: ezek az API angol szövegei.
- Az idők UTC-ben vannak, az app a készülék időzónájában mutatja őket.
- Új bajnokság a `leagues` táblába felvett sorral jön, a tabellája magától letöltődik.
- **Hiányzók:** a sérülés vagy betegség okát nem tároljuk, mert egészségügyi adat; csak azt, hogy a játékos nem játszik, kérdéses vagy el van tiltva.
- **Öngól:** az API nem írja le, melyik csapathoz sorolja. A letöltés ahhoz a csapathoz teszi, amellyel az események kiadják a végeredményt, vagyis amelyik a gólt kapta a javára.
- **Csere:** az API nem egységes abban, melyik játékos jön be, ezért az app csak a két nevet írja ki.

## Letöltés
A `sync-match-data` cron feladat ötpercenként megnézi, mi esedékes, és csak akkor hívja a `sync-fixtures` függvényt.

| Feladat | Mikor esedékes |
| --- | --- |
| `details` | felállásért a kezdés előtti órában, 10 percenként; a végéért 110 perccel a kezdés után, egyre ritkábban, legfeljebb 3 napig; végül egyszer 6 óra múlva a javított statisztikáért |
| `absences` | a következő két nap meccseire négyóránként |
| `tables` | naponta egyszer, és a bajnokság meccsnapjain óránként. Ha a `more_less_enabled` vagy a `card_battle_enabled` nem 0, az előző szezoné is, szezononként egyszer, ötpercenként öt bajnokságé, akkor is, ha a mostani nem esedékes; sikertelen letöltés után 7 nap szünet |
| `crests` | amíg egy csapatnak nincs címere; sikertelen letöltés után 7 nap szünet |

- Egy `details` vagy `absences` hívás 20 meccset ad vissza, a `details` az eredményükkel együtt. Egy tabella két hívás.
- Hét bajnoksággal ez naponta nagyságrendileg 60–180, 21-gyel legfeljebb kb. 550 hívás (becslés) a Pro csomag 7500-ából.
- Élő állás még nincs; a táblák és a letöltés erre bővíthető.

## Olvasás
Vendég is hívhatja mindet.
- `get_match(p_fixture_id)`: egy meccs minden adata, a két csapat tabellahelyével, vagy `null`. Ami nem ismert, az benne `null`.
- `get_league_table(p_league_id)`: tabella és góllövők, vagy `null`.
- `list_club_crests()`: a címerrel rendelkező csapatok neve, azonosítója és a kép verziója. Két azonos nevű csapat kimarad.
- `club_crest(p_club_id, p_version)`: maga a kép (`Accept: image/png`). A böngésző tartósan megőrzi, új kép új verzióval jön.

## Az appban
- Meccs oldala: `/matches/match/<azonosító>`. A meccskártyáról, a szelvény tippjéről, a kihívásból, a csapatmeccsből és a barátok tippjeiből nyílik. Csak azok a részei látszanak, amelyekhez van adat.
- Bajnokság oldala: `/matches/league/<azonosító>`, a meccslista bajnokságcíméről nyílik.
- A `TeamPicture` mindenhol a címert mutatja, ha van; betöltés közben és hiba esetén a rajzolt mez látszik.

## Ellenőrzés
- `supabase/sql_checks/match_data_checks.sql`, `supabase/sql_checks/match_page_checks.sql`
- `supabase/functions/sync-fixtures/match_data_test.ts`
- `app/test/widget/league_test.dart`, `app/test/widget/match_page_test.dart`
