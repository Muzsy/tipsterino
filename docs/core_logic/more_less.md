# Több vagy kevesebb?

Gyors játék a gép vagy legfeljebb hét barát ellen, kb. két perc. A kérdés mindig ugyanaz: a következő csapatnak több gólja, győzelme és így tovább van-e, mint az előzőnek, vagy kevesebb? A szabályokat Ákos hagyta jóvá (2026-12-31). Tét, nevezési díj és nyeremény nincs, és ne is legyen (Stripe).

## Beállítások
| `app_settings` kulcs | Alapérték | Mit állít |
| --- | --- | --- |
| `more_less_enabled` | 0 | 0 = ki, 1 = be, 2 = csak a tesztelőknek |
| `more_less_machine_per_day` | 3 | naponta ennyi játék a gép ellen; barátok ellen korlátlan |
| `member_more_less_machine_per_day` | 10 | ugyanez klubtagnak |
| `more_less_answer_hours` | 24 | ennyi ideig pótolhatja, aki nem volt itt |
| `more_less_lobby_seconds` | 120 | legfeljebb ennyit várunk az itt lévő barátokra |
| `more_less_question_seconds` | 10 | barátok ellen ennyi idő van egy kérdésre |
| `more_less_repeat_days` | 30 | ennyi napig nem jön elő újra ugyanaz a párosítás |
| `more_less_min_matches` | 6 | ennyi lejátszott meccs alatt az előző szezonról kérdez |

A `match_data_enabled` is kell hozzá, mert a számok a tabellából jönnek (`docs/core_logic/match_data.md`).

**Bekapcsolás előtt** ki kell adni az adatkezelési tájékoztató új szövegét is, amely szerint a válaszokat tároljuk, és a játék résztvevői látják egymásét. A szöveget Ákos 2026-12-31-én jóváhagyta.

## Szabályok
- Két félidő, félidőnként öt kérdés. A jó válasz egy gól; aki téved, az is tovább játszik.
- **Kapitányi karszalag:** félidőnként egyszer. A jó válasz két gólt ér, a rosszért nem jár levonás.
- Mindenki ugyanazokat a kérdéseket kapja. Egy szám és a többiek válasza csak a saját válasz után jut el az appba.
- **Döntetlen:** a gép ellen és két élő játékosnál újabb kérdések jönnek (a harmadik kör), legfeljebb öt. Társaságban, vagy ha valaki később játszik, marad a holtverseny.
- **Jutalom:** közös a többi gyors játékkal. A nap első győzelme gyors játékban `penalty_first_win_xp` XP, és hetente összesen `shop_penalties_per_week` gyors játékért jár TippDuck.

## Miről kérdez
Kézzel írt kérdés nincs, a szerver sorsol (`draw_more_less_round()`).

| Téma | Mezők |
| --- | --- |
| lőtt és kapott gól, győzelem, döntetlen, vereség, pontszám | `goals_for`, `goals_against`, `won`, `drawn`, `lost`, `points` |
| otthon és idegenben lőtt gól, hazai és idegenbeli győzelem | `home_goals`, `away_goals`, `home_won`, `away_won` |
| az utolsó öt bajnoki meccs góljai | `last5_goals`; az előző szezonról nincs |
| játékosok góljai a góllövőlistáról | `scorer_goals` |

- **Egy félidő, egy bajnokság** (Ákos döntése): eltérő bajnokságok csapatait nem hasonlítjuk össze. Aki a többiekhez képest kettőnél több meccsel van lemaradva, kimarad.
- **Egyértelmű kérdés** (Ákos elve): mindig benne van a szezon és az, hogy mit számolunk, alatta a bajnokság neve és hogy csak a bajnoki meccsek számítanak. Új témánál is.
- **Ne legyen betanulható:** ugyanaz a párosítás ugyanabban a témában 30 napig nem jön elő egyik játékosnál sem, és két egymás utáni játék témái eltérnek. Ha már minden párosítás volt, inkább ismétel.
- **Nehezedik:** félidőn belül egyre kisebb a különbség. Két egyforma szám nem kerül egymás mellé.
- **Szezon elején** az előző szezon végeredményéről kérdez (`previous_league_tables`). Egy játékon belül a kettő nem keveredik.

## Hogyan működik
Migráció: `20261231010000_more_less.sql`. Táblák: `more_less_games`, `more_less_players`, `more_less_rounds`, `more_less_answers`; közvetlenül nem olvashatók.

- `get_more_less_options()`, `start_more_less_game()`, `answer_more_less_invitation()`, `continue_more_less_game()`, `answer_more_less_question()`, `get_more_less_game()`, `get_more_less_games()`. Az ismételt hívás nem változtat semmin. Elutasítás okai: `not_found`, `no_data`, `too_many_games`, `not_friends`, `already_open`, `declined_today`, `closed`.
- **Aki itt van,** felugró jelzést kap, és a várószobából együtt indulnak (`party`). Egyszerre látják a kérdéseket; a következő akkor jön, ha mindenki válaszolt, vagy lejárt az idő.
- **Aki nincs itt,** 24 óráig egyedül pótolja. Nála a kérdés ideje akkor indul, amikor kéri a következőt (`continue_more_less_game()`).
- Élőben az app másodpercenként kérdez, és az idő múlását is ez a hívás dönti el. A magukra hagyott játékokat a `close-more-less-games` feladat zárja le percenként.
- Az idő hátralévő ezredmásodpercként jön (`ms_left`), mert egy telefon órája tévedhet.
- Események: `user_events`, `more_less` típus. Zárt oldalnál push is megy.

## Az appban
`app/lib/src/features/more_less/`. Útvonalak: `/more-less` (ellenfél és bajnokság), `/more-less/:gameId` (meghívás, játék, félidő, eredmény).

- A `MoreLessGameScreen` előbb megmutatja a választ, és csak utána a következő kérdést.
- A számok halomként gyűlnek (`pile.dart`): kinézetenként labdák, szurkolók vagy gombok, a győzelmeknél kupák. A vonalhoz közeledve lassul. Kikapcsolt animációnál azonnal kész.
- **Telefonon görgetés nélkül** elér minden gomb, mert közben megy az idő: a `MoreLessLayout` előbb a kérdésnek és a gomboknak ad helyet, a halmok a maradékot kapják. Alacsony képernyőn (böngészősávok mellett) kisebb a kérdés betűje és a karszalag sora.
- Számítógépen a fel és a le nyíllal is lehet válaszolni.
- A magyar névelőt a `withHungarianArticle()` választja ki.
- A képeket a `scripts/more_less_images.mjs` készíti.

## Ellenőrzés
`supabase/sql_checks/more_less_checks.sql`, `app/test/widget/more_less_test.dart`, `app/test/unit/more_less_test.dart`, `app/test/unit/hungarian_article_test.dart`
