# `leagues`, `fixtures`, `odds`

## 🎯 Funkció
A kínált bajnokságok, a meccsek és az 1X2 oddsok. Csak a szerver írja őket, az app a `list_upcoming_fixtures()` függvényen át olvas.

## 🧠 Fejlesztési részletek
| Tábla | Kulcs | Tartalom |
| --- | --- | --- |
| `leagues` | API-Football bajnokság-azonosító | név, ország, országkód, sorrend, `is_enabled`, `is_featured`, `is_reserve`, `odds_synced_at` |
| `fixtures` | API-Football meccsazonosító | bajnokság, szezon, kezdés (UTC), állapotkód, csapatok, `home_goals` és `away_goals` |
| `odds` | meccs | a három odds, a fogadóiroda azonosítója, `updated_at`, `synced_at` |

- **Jogosultság:** `anon` és `authenticated` egyik táblát sem éri el. A `service_role` írja őket a `sync-fixtures` Edge Functionből.
- **Bajnokság ki- és bekapcsolása:** a kezelőfelület Bajnokságok fülén (`staff_set_league_state()`): bekapcsolva, tartalék vagy kikapcsolva (`is_enabled`, `is_reserve`). A fülön látszik, hány meccs van a következő 7 napban, és hányhoz van odds. Kikapcsolt bajnokságot a betöltés kihagy, a lista nem mutat. A meccseire leadott szelvények eredményét ilyenkor is lekérjük.
- **Tartalék bajnokság:** `is_enabled` és `is_reserve` egyszerre igaz. Csak azok a meccsei kerülnek a `fixtures` táblába, amelyek egy kevés meccses napot töltenek fel, ezért ami tárolva van, az ki van téve (`docs/setup/fixtures_sync.md`).
- **Kiemelt bajnokság:** `is_featured`. Aki még nem választott magának, annál ezek számítanak saját bajnokságnak.
- **Országkód:** ISO 3166 (`GB-ENG`, `GB-SCT` is), az európai kupáknál `EU`. Az ország nevét az app írja ki a `league_country` szövegből; új országnál ezt kell bővíteni, addig az ország neve kimarad.
- **Új bajnokság:** migrációval kerül a táblába. Sorrend: a kiemeltek 100 alatt, mert a közös játékok (napi kérdés, a gép fordulója, csapatmeccs) ez alapján választanak meccset.
- **Állapot:** `fixtures.status` az API-Football rövid kódja. Fogadni csak `NS` (nem kezdődött el) meccsre lehet.
- **Eredmény:** a rendes játékidő gólszámai, hosszabbítás nélkül. Csak `FT`, `AET` és `PEN` állapotnál van kitöltve. Az állapotok jelentése: `docs/core_logic/ticket_settlement.md`.
- **Csapatok:** `home_club_id` és `away_club_id` a `clubs` táblára mutat; a régebben tárolt meccseknél üres.
- **Odds kora:** `odds.synced_at` az utolsó sikeres letöltés, amelyben a forrás még kínálta az oddsot. Az elavulás ebből számít, így leállt letöltésnél vagy visszavont oddsnál a fogadás letiltódik.
- **Utolsó változás:** `odds.updated_at` a forrás saját ideje, az app ezt írja ki. A forrás ritkán lépteti (napokig is állhat), ezért az elavuláshoz nem használható.

### `list_upcoming_fixtures()`
A következő 7 nap `NS` állapotú meccsei a bekapcsolt bajnokságokból. Vendég is hívhatja.
- `betting_closes_at` = kezdés mínusz `bet_close_minutes`.
- `odds_expire_at` = `odds.synced_at` plusz `odds_stale_hours`.

A két beállítás az `app_settings` táblában van. A szelvény leadásakor a `submit_ticket()` ugyanezeket újra ellenőrzi (`docs/data_model/tickets_table_doc.md`).

### `list_leagues()`
A bekapcsolt bajnokságok, azok is, amelyeknek most nincs meccsük; a tartalékok csak akkor, ha a következő 7 napban van kitett meccsük (`is_reserve`). Vendég is hívhatja.

## 🧪 Tesztállapot
`supabase/sql_checks/leagues_checks.sql`, `supabase/sql_checks/reserve_leagues_checks.sql`, `supabase/sql_checks/fixtures_and_odds_checks.sql`

## 📎 Kapcsolódások
- `docs/setup/fixtures_sync.md`
- `docs/data_model/app_settings_table_doc.md`
