# Ranglista

A lezárt szelvények nettó eredménye szerint rangsorol. XP, bónusz és egyenleg nem számít bele, és a válaszban sincs egyenleg.

## Olvasás: `get_leaderboard(p_period, p_scope)`
- `p_period`: `week`, `month` vagy `all`. `p_scope`: `everyone` (alap) vagy `friends` (a hívóval együtt).
- Csak bejelentkezve hívható. Vendégnek a név és az eredmény alapból nem lehet nyitott (GDPR 25. cikk (2) bekezdés).

| Mező | Tartalom |
| --- | --- |
| `starts_at`, `ends_at` | az időszak, a vége már nem része; `all` esetén `null` |
| `updated_at` | a számítás ideje; a lista minden hívásnál frissen készül |
| `min_tickets` | ennyi nyert vagy vesztett szelvénytől jár helyezés (`leaderboard_min_tickets`) |
| `entries` | az első 100 sor: `rank`, `user_id`, `nickname`, `avatar_key`, `net`, `won`, `lost` |
| `me` | a hívó saját sora akkor is, ha nincs az első 100-ban; a minimum alatt a `rank` `null` |

A találati arányt az app számolja: `won / (won + lost)`, ahogy a profilon.

## Szabályok
- A szelvény a lezárás ideje szerinti időszakba számít. A hét hétfőn, a hónap elsején 0:00-kor vált, magyar idő szerint.
- Visszatérített és nyitott szelvény nem számít.
- Sorrend: nettó eredmény, találati arány, szelvények száma. Teljes egyezésnél a helyezés azonos, a következő hely kimarad (1, 2, 2, 4).
- Letiltott pár egyik tagja sem látja a másikat.
- Privát profil (`profile_visibility.rank`) csak a barátai baráti listáján és a saját listáján szerepel.
- Aki rejtve van, helyet sem foglal: a hiányzó sorszám elárulná a tiltást. Ezért két néző ugyanazt a felhasználót eltérő helyen láthatja.

## Az oldal kinézete
Az első három bejegyzés dobogón áll (`Podium`), a negyediktől lista. A fokokon az eredmény, a szelvények száma és a találati arány áll. Vendég a dobogóról sem nyithat profilt.

## A hét és a hónap lezárása
Kapcsoló: `period_results_enabled` (0 = ki, alapérték). Tesztelői állása nincs, mert az érmet mások is látják. Bekapcsoláskor az éppen lezárt hét és hónap rögtön eredményt kap.
- A `close_periods()` tízpercenként fut, és minden lezárt hetet és hónapot egyszer zár le. A szelvény a lezárása szerinti időszakba tartozik, ezért az eredmény később nem változik.
- **Kártya a főoldalon** mindenkinek, akinek volt nyert vagy vesztett szelvénye: helyezés, nettó eredmény, a legnagyobb oddsú találat, és ki végzett a barátok élén. Hét napig látszik, vagy amíg a játékos bezárja.
- **Érem:** a mindenkire kiterjedő lista első három helyezettjének. Privát profil nem kap helyezést. Holtversenynél többen is kaphatják. Az értesítés `medal` esemény, a `code` az időszak, az `amount` a helyezés.
- **Profil:** az érmeket az látja, aki a statisztikát is, és csak addig, amíg a játékos ranglistája nyilvános.
- **Jel az avatár sarkában:** a legutóbbi lezárt hónap első három helyezettjénél, a következő hónap végéig (`get_month_winners()`).
- Éremért XP és TippCoin nem jár.

## Bővítés
- `rank_users(felhasználók, kezdet, vég)` az egyetlen rangsoroló függvény. A csapatranglista ugyanezt hívja majd a tagok listájával.
- `period_bounds(időszak, időpont)` adja a magyar idő szerinti nap, hét és hónap határait.
- Felfüggesztés ma nincs. Ha bekerül, a `get_leaderboard` felhasználószűrésébe kell felvenni.

## Ellenőrzés
`supabase/sql_checks/leaderboard_checks.sql`, `supabase/sql_checks/period_results_checks.sql`
