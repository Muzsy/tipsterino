# `leagues`, `fixtures`, `odds`

## 🎯 Funkció
A kínált bajnokságok, a meccsek és az 1X2 oddsok. Csak a szerver írja őket, az app a `list_upcoming_fixtures()` függvényen át olvas.

## 🧠 Fejlesztési részletek
| Tábla | Kulcs | Tartalom |
| --- | --- | --- |
| `leagues` | API-Football bajnokság-azonosító | név, ország, sorrend, `is_enabled` |
| `fixtures` | API-Football meccsazonosító | bajnokság, szezon, kezdés (UTC), állapotkód, csapatok, `home_goals` és `away_goals` |
| `odds` | meccs | a három odds, a fogadóiroda azonosítója, a forrás frissítési ideje |

- **Jogosultság:** `anon` és `authenticated` egyik táblát sem éri el. A `service_role` írja őket a `sync-fixtures` Edge Functionből.
- **Bajnokság ki- és bekapcsolása:** a `leagues.is_enabled` mezővel, a Supabase kezelőfelületén. Kikapcsolt bajnokságot a betöltés kihagy, a lista nem mutat. A meccseire leadott szelvények eredményét ilyenkor is lekérjük.
- **Állapot:** `fixtures.status` az API-Football rövid kódja. Fogadni csak `NS` (nem kezdődött el) meccsre lehet.
- **Eredmény:** a rendes játékidő gólszámai, hosszabbítás nélkül. Csak `FT`, `AET` és `PEN` állapotnál van kitöltve. Az állapotok jelentése: `docs/core_logic/ticket_settlement.md`.
- **Csapatok:** `home_club_id` és `away_club_id` a `clubs` táblára mutat; a régebben tárolt meccseknél üres.
- **Odds kora:** `odds.updated_at` a forrás ideje, nem a letöltésé. Az elavulás ebből számít.

### `list_upcoming_fixtures()`
A következő 7 nap `NS` állapotú meccsei a bekapcsolt bajnokságokból. Vendég is hívhatja.
- `betting_closes_at` = kezdés mínusz `bet_close_minutes`.
- `odds_expire_at` = az odds frissítése plusz `odds_stale_hours`.

A két beállítás az `app_settings` táblában van. A szelvény leadásakor a `submit_ticket()` ugyanezeket újra ellenőrzi (`docs/data_model/tickets_table_doc.md`).

## 🧪 Tesztállapot
`supabase/sql_checks/fixtures_and_odds_checks.sql`

## 📎 Kapcsolódások
- `docs/setup/fixtures_sync.md`
- `docs/data_model/app_settings_table_doc.md`
