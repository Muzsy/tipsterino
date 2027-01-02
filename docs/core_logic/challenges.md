# Baráti kihívás

Két barát ugyanarra a 3–5 meccsre tippel. Minden találat a tipp oddsát éri pontban, a több pont nyer. TippCoin-tét nincs, a győztes XP-t kap. Meccskérdések is adhatnak pontot: `docs/core_logic/match_questions.md`.

## Menete
| Állapot | Jelentés |
| --- | --- |
| `invited` | a kihívó már tippelt, a másik fél még nem válaszolt |
| `accepted` | mindkét fél tippelt |
| `finished` | minden meccs eldőlt; `winner_side` a győztes oldal, döntetlennél `null` |
| `declined`, `expired` | elutasítva, illetve nem jött válasz a zárásig |

- **Zárás:** az első meccs kezdése előtt `bet_close_minutes` perccel. Addig lehet elfogadni, elutasítani és mindkét félnek a tippjén változtatni. Későbbre tett meccs nem nyitja újra.
- **Odds:** a létrehozáskor rögzül, így ugyanaz a tipp mindkét félnek ugyanannyit ér.
- **A másik tippje** meccsenként, a kezdés után látszik. Egyetlen helyen kerül ki a szerverről: `challenge_to_json()`.
- **Eredmény:** ugyanaz a szabály dönti el, mint a szelvénynél (`docs/core_logic/ticket_settlement.md`). Érvénytelen meccs mindkét félnél 0 pont. Ha bármelyik fél a tényleges kezdés után tippelt egy előrehozott meccsre, az a meccs mindkettőjüknél érvénytelen.
- **Tiltás:** a nyitott kihívást törli, a lezártat a két fél elől elrejti. **Fióktörlés** a felhasználó minden kihívását törli, az értesítéseikkel együtt.
- **Visszavágó:** a befejezett kihívás oldalán egy gomb új kihívást nyit ugyanannak a barátnak. Ugyanazok a korlátok érvényesek rá.
- **A szelvényről és leadott szelvényről:** ha a szerkesztett szelvényen minden tipp nyitott, illetve egy leadott nyitott szelvényen van még fogadható tipp, a „Kihívok vele egy barátot” gomb a barátválasztón át az új kihívásba viszi a még nyitott tippeket (legfeljebb `challenge_max_matches` darabot). Ha kevesebb tipp van a minimumnál, ott kiegészíthető; a szelvény megmarad. Kapcsoló: `slip_challenge_enabled`, alapból 0, 2 = csak a tesztelőknek.
- A barátság megszüntetése a már elküldött kihívást nem érinti.

## Függvények
| Függvény | Feladat |
| --- | --- |
| `create_challenge(kérésazonosító, barát, tippek)` | kihívás a saját tippekkel; ugyanaz a kérés ugyanazt a kihívást adja |
| `submit_challenge_tips(id, tippek)` | a kihívott első tippjei elfogadást jelentenek, a későbbiek módosítást |
| `get_challenges_left()` | hány kihívást indíthat még ma a hívó; elfogadni korlátlanul lehet |
| `get_friends_declined_today()` | azok a barátok, akiket a hívó az elutasításaik miatt ma már nem hívhat ki |
| `decline_challenge(id)` | elutasítás, csak a kihívottnak |
| `get_challenge(id)`, `list_challenges(lezárt, …)` | olvasás a hívó szemszögéből, lapozás a `list_tickets` mintájára |

A tippek alakja: `[{"fixture_id": 1, "outcome": "home"}]`, minden meccsre pontosan egy. Hibás alaknál `22023` hiba.

Elutasítás: `{"status": "rejected", "reason": …}`

| `reason` | További mezők |
| --- | --- |
| `wrong_match_count` | `min`, `max` |
| `matches_unavailable` | `fixture_ids`: zárt vagy friss odds nélküli meccsek |
| `too_many_challenges` | `limit`: magyar naponta ennyi indítható (`challenges_per_day`, 2); a visszavágó és a lejárt is számít, az elutasított nem |
| `declined_today` | `limit`: ennyi elutasítás után (`challenge_declines_per_friend`, 2) aznap nem hívható ki újra ugyanaz a barát |
| `duplicate_fixture`, `not_friends`, `not_found`, `not_open`, `closed` | – |

A válaszban `result` a hívó szemszögéből `won`, `lost` vagy `draw`, `record` pedig a két fél eddigi mérlege.

## Lezárás: `settle_challenges()`
Ötpercenként fut, a szelvényekkel együtt. A meccs eredménye a `challenge_fixtures.result` mezőbe kerül, és utána nem változik. Az ismételt futás nem ad újabb XP-t vagy értesítést.

## Csapatok
A heti csapatmeccs külön táblákban él, mert ott mindenki ugyanarra a fordulóra tippel, és a csapat átlaga számít: `docs/core_logic/teams.md`.

## Ellenőrzés
`supabase/sql_checks/challenges_checks.sql`, `scripts/check_settlement.sh`
