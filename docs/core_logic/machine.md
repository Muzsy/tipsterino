# Győzd le a gépet

Heti játék barát nélkül is: a játékos ugyanarra az 5 meccsre tippel, mint a gép. Pontozása a kihívásé (`docs/core_logic/challenges.md`): a találat a tipp oddsát éri. TippCoin-tét nincs, a győzelem XP-t ér.

## Be- és kikapcsolás
| `app_settings` kulcs | Alapérték | Mit állít |
| --- | --- | --- |
| `machine_enabled` | 0 | 0 = ki, 1 = be, 2 = csak a tesztelőknek. Kikapcsolva nem indul új forduló, és nem lehet tippelni; a már futót a szerver végigviszi |
| `machine_round_matches` | 5 | meccsek száma egy héten |
| `machine_round_min_matches` | 3 | péntektől ennyi meccs is elég |
| `machine_win_xp` | 30 | a győzelem XP-je |

Bekapcsolás előtt az adatkezelési tájékoztatóba be kell kerülnie, hogy ezeket a tippeket is tároljuk.

## A forduló
- Kedden 10:00-tól indul, a hét péntek–vasárnapi meccseiből. A meccseket ugyanaz a szabály választja, mint a csapatmeccsnél: `week_fixtures()`.
- Az odds az induláskor rögzül. Tippelni és módosítani az első meccs kezdése előtt `bet_close_minutes` perccel lehet, mindegyik meccsre kell tipp.
- A `settle_machine_rounds()` ötpercenként zár le, a szelvényekével azonos szabályokkal. Érvénytelen meccs mindkét félnél 0 pont.

## A gép tippje
- Az API-Football előrejelzésének legvalószínűbb kimenetele, egyenlőségnél a kisebb oddsú. Előrejelzés nélkül a legkisebb odds.
- A `sync-fixtures` `predictions` feladata tölti le, meccsenként egy hívással, naponta kétszer; a hiányzót háromóránként kéri újra. Az ingyenes csomaggal is lefut, és nem függ a `match_data_enabled` kapcsolótól.
- A tippelés zárása után nem változik.
- **Csak a meccs kezdése után kerül ki a szerverről**, a `get_machine_round()` válaszában: a gép ellenfél, nem tippadó.

## Függvények
- `get_machine_round()`: a legutóbbi forduló a hívó szemszögéből. A meccsek alakja a `get_challenge()` válaszáé, a gép tippje a `their_outcome`.
- `submit_machine_tips(p_round_id, p_tips)`: `{"status": "saved"}` vagy elutasítás `closed`, `not_found` okkal.

## Ellenőrzés
`supabase/sql_checks/machine_checks.sql`, `supabase/functions/sync-fixtures/match_data_test.ts`, `app/test/widget/machine_test.dart`
