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

## Bővítés
- `rank_users(felhasználók, kezdet, vég)` az egyetlen rangsoroló függvény. A csapatranglista ugyanezt hívja majd a tagok listájával.
- `period_bounds(időszak, időpont)` adja a magyar idő szerinti nap, hét és hónap határait.
- Felfüggesztés ma nincs. Ha bekerül, a `get_leaderboard` felhasználószűrésébe kell felvenni.

## Ellenőrzés
`supabase/sql_checks/leaderboard_checks.sql`
