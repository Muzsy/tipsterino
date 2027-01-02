# Győzd le a gépet

Heti játék barát nélkül is: a játékos ugyanarra az 5 meccsre tippel, mint a gép. Pontozása a kihívásé (`docs/core_logic/challenges.md`): a találat a tipp oddsát éri. TippCoin-tét nincs, a győzelem XP-t ér.

## Be- és kikapcsolás
| `app_settings` kulcs | Alapérték | Mit állít |
| --- | --- | --- |
| `machine_enabled` | 0 | 0 = ki, 1 = be, 2 = csak a tesztelőknek. Kikapcsolva nem indul új forduló, és nem lehet tippelni; a már futót a szerver végigviszi |
| `machine_round_matches` | 5 | meccsek száma egy héten |
| `machine_round_min_matches` | 3 | péntektől ennyi meccs is elég |
| `machine_win_xp` | 30 | a heti forduló győzelmének XP-je |
| `machine_games_enabled` | 0 | játék bármikor, választott meccsekre: 0 = ki, 1 = be, 2 = csak a tesztelőknek. A `machine_enabled` is kell hozzá |
| `machine_game_win_xp` | 10 | választott játék: az egy nap indított játékok első győzelmének XP-je |
| `machine_games_per_day` | 1 | választott játék: ennyit indíthat egy játékos egy magyar nap alatt |

Bekapcsolás előtt az adatkezelési tájékoztatóba be kell kerülnie, hogy ezeket a tippeket is tároljuk. A választott játék szövege az ÁSZF-ben és a tájékoztatóban benne van; a `machine_games_enabled` bekapcsolása előtt az oldalakat is ki kell adni.

## A forduló
- Kedden 10:00-tól indul, a hét péntek–vasárnapi meccseiből. A meccseket ugyanaz a szabály választja, mint a csapatmeccsnél: `week_fixtures()`.
- Az odds az induláskor rögzül. Tippelni és módosítani az első meccs kezdése előtt `bet_close_minutes` perccel lehet, mindegyik meccsre kell tipp.
- A `settle_machine_rounds()` ötpercenként zár le, a szelvényekével azonos szabályokkal. Érvénytelen meccs mindkét félnél 0 pont.

## Játék bármikor
A játékos maga választ 3–5 meccset (`challenge_min_matches`, `challenge_max_matches`), és a tippjeivel együtt indítja a játékot.
- Ugyanazokban a táblákban van, mint a heti forduló: a `machine_rounds` sorában a `week` üres, a `user_id` a játékos. Ami a heti fordulóról szól, az a `week is not null` sorokat nézze.
- Az odds az indításkor rögzül. A határidő, a módosítás, a pontozás és a lezárás a heti fordulóéval azonos.
- XP az egy magyar napon indított játékok első győzelméért jár, a lezárás sorrendjében; mindegy, hányadikként indította. További győzelem 0 XP. A kapott értéket a `machine_rounds.win_xp` őrzi.
- A felület a `started_today` mezőből tudja, hogy indítható-e még ma játék.
- Más nem látja, és a fiókkal együtt törlődik.
- A játékos a szerkesztett szelvényről (`from=slip`) és egy leadott, még nyitott meccseket tartalmazó szelvény oldaláról (`ticket=<id>`) is indíthat választott meccses játékot: a még nyitott tippek legfeljebb `challenge_max_matches` darabig előre ki vannak töltve, és szabadon módosíthatók.
- A lezárás eseményének adatában `game_id` is van, ez nyitja meg a játékot.

## A gép tippje
- Az API-Football előrejelzésének legvalószínűbb kimenetele, egyenlőségnél a kisebb oddsú. Előrejelzés nélkül a legkisebb odds.
- A `sync-fixtures` `predictions` feladata tölti le, meccsenként egy hívással, naponta kétszer; a hiányzót háromóránként kéri újra. Választott játékhoz meccsenként egy előrejelzés elég, a hiányzót 12 óránként kéri újra; ha egy másik játék már letöltötte, azt veszi át. Az ingyenes csomaggal is lefut, és nem függ a `match_data_enabled` kapcsolótól.
- A tippelés zárása után nem változik.
- **Csak a meccs kezdése után kerül ki a szerverről**, a `get_machine_round()` válaszában: a gép ellenfél, nem tippadó.

## Függvények
- `get_machine_round()`: a legutóbbi forduló a hívó szemszögéből. A meccsek alakja a `get_challenge()` válaszáé, a gép tippje a `their_outcome`.
- `submit_machine_tips(p_round_id, p_tips)`: `{"status": "saved"}` vagy elutasítás `closed`, `not_found` okkal. Választott játékra is ez való.
- `get_machine_games()`: a hívó futó és utolsó tíz lezárt választott játéka, a `get_machine_round()` alakjában.
- `start_machine_game(p_request_id, p_tips)`: `{"status": "created", "game": …}` vagy elutasítás `not_found`, `wrong_match_count`, `duplicate_fixture`, `too_many_games`, `matches_unavailable` okkal. Ugyanazzal a `p_request_id`-vel ismételhető.

## Ellenőrzés
`supabase/sql_checks/machine_checks.sql`, `supabase/sql_checks/machine_games_checks.sql`, `supabase/functions/sync-fixtures/match_data_test.ts`, `app/test/widget/machine_test.dart`
