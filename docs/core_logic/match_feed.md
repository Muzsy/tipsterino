# Meccskártyák a barátok tippjeivel

Meccsenként egy kártya: a barátok tippjei a kezdéskor fordulnak fel, előtte csak a tippelő barátok száma látszik.

**Kikapcsolva kerül ki** (`feed_enabled = 0`). Bekapcsolni csak akkor szabad, ha az adatkezelési tájékoztató már leírja, hogy a barátok látják a tippeket, és a játékosok értesültek róla. A bekapcsolás pillanata előtt leadott tipp másnak soha nem jelenik meg (`feed_since()`: a beállítás utolsó módosítása).

## Mi látszik
| | Kezdés előtt | Kezdés után |
| --- | --- | --- |
| Barátok | csak a számuk (`friend_count`) | név, avatar, kimenetel, reakciók |
| Saját tipp | igen | igen, a kapott reakciókkal |
| Eredmény | – | csak a meccs végén; élő gólt nem mutatunk, mert az adat késik |
| Minden játékos megoszlása | – | százalékban, ha nincs barát a kártyán, és legalább `feed_min_tippers` ember tippelt |

- A tét, a nyeremény, a szelvény többi része és a kihívásban adott tipp soha nem kerül ki.
- Elhalasztott meccs tippjei újra rejtve vannak, mert a meccsre megint lehet fogadni. Elmaradt és nem a pályán eldőlt meccsnek nincs kártyája.
- Ugyanaz a tipp több szelvényen egy tipp. Aki többféle kimenetelt tippelt, annál mind látszik.
- Kártya a kezdés előtt 24 órától a kezdést követő nap végéig van (magyar idő). Sorrend: elöl, amelyen barát van, azon belül a mostanihoz legközelebbi kezdés.

## Ki látja
- Csak az elfogadott barát. A tiltás és a barátság megszüntetése azonnal elrejti a tippeket, és törli egymásnak adott reakcióikat.
- `set_tips_shared(false)`: a felhasználó tippjei senkinél nem látszanak, a számban és a megoszlásban sem. Alapból be van kapcsolva (Ákos döntése, 2026-12-26). A `profile_visibility.tips` tárolja; a `tickets` oszlop a teljes szelvényről szól, és azt ma senki nem látja.

## Függvények (csak bejelentkezve)
| Függvény | Feladat |
| --- | --- |
| `get_match_feed(limit)` | a kártyák tömbje; kikapcsolt állapotban üres |
| `react_to_tip(meccs, felhasználó, reakció)` | `clap`, `sweat`, `fire`, `shock`, a szintekért kapott reakciók (`level_rewards`), vagy `null` a visszavonáshoz; `false`, ha nincs ilyen látható tipp |
| `get_tips_shared()`, `set_tips_shared(be)` | a saját kapcsoló |

A reakcióknál csak a darabszám látszik, a név nem. A tippelő naponta egy `tip_reactions` eseményt kap, amelynek az `amount` mezője az aznapi reakciók száma.

## Képernyők
- Főoldal: „Barátaid tippjei”, legfeljebb három kártyával; az „Összes” a `/friends-tips` oldalra visz. Kikapcsolt állapotban (`feed_enabled` = 0) a blokk és a beállítás sem látszik, az oldal címe pedig a főoldalra visz.
- Kezdés előtt lefordított kártyák, a kezdéskor az app magától újratölt. Barátra koppintva reagálni vagy írni lehet neki.
- Kezdés után felül egysoros oddsok, alattuk csak azok a kimenetelek, amelyekre valaki tippelt, a tippelőkkel egymás mellett. Egy kimenetelnél legfeljebb öten látszanak, afölött négyen és egy gomb a többiekhez.
- Barát nélkül meghívó látszik. A beállításokban a „A barátaim látják a tippjeimet” kapcsoló.
- A reakciók rajzok (`app/assets/reactions/`, Noto Emoji), mert böngészőben az emojihoz külön betűkészlet kellene.

## Bővítés csapatokra
A `friends_sharing_tips()` mondja meg, kiknek a tippje látszik. Csapatkártyához ugyanez kell a csapattagok listájával.

## Ellenőrzés
`supabase/sql_checks/match_feed_checks.sql`
