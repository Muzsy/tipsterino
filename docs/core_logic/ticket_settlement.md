# Szelvények elszámolása

## 🎯 Funkció
A meccsek eredményéből emberi beavatkozás nélkül lezárja a tippeket és a szelvényeket, jóváírja a nyereményt vagy a visszajáró tétet, és értesítést ír.

## 🧠 Fejlesztési részletek
| Cron feladat | Mikor | Mit csinál |
| --- | --- | --- |
| `sync-results` | 5 percenként | Letölti az esedékes meccsek állapotát, amelyekre nyitott tipp vár, kikapcsolt bajnokságból is. Ha nincs ilyen, nem indul API-hívás |
| `settle-tickets` | 5 percenként, 2 perccel később | `settle_tickets()`: a tárolt eredményekből számol el, hálózat nélkül |
| `settlement-alerts` | 15 percenként | `update_settlement_alerts()`: jelzi az elakadt meccseket |

### Mikor kérdezünk rá egy meccsre
A napi API-keret miatt nem minden futás kérdez. Az első kérés a kezdés után 110 perccel esedékes, a következők eleinte 10 percenként, aztán egyre ritkábban, legfeljebb 3 óránként (`fixtures_due_for_result()`). A várakozás lejárta után egy kérés azonnal megy. A sikertelen kérés is számít (`fixtures.result_requested_at`), így kiesés alatt sem fogy gyorsabban a keret. Egy kérés 20 meccsre szól.

### Meccsállapotok (API-Football)
| Kód | Jelentés | A tipp |
| --- | --- | --- |
| `FT`, `AET`, `PEN` | vége rendes játékidőben, hosszabbítás után, tizenegyesekkel | a rendes játékidő eredménye dönt (`score.fulltime`) |
| `CANC`, `AWD`, `WO` | elmarad, technikai vereség, játék nélküli győzelem | azonnal érvénytelen |
| `PST`, `SUSP`, `INT`, `ABD` | elhalasztva, felfüggesztve, megszakítva, félbeszakadt | vár, a határidő után érvénytelen |
| `TBD`, `NS`, `1H`, `HT`, `2H`, `ET`, `BT`, `P`, `LIVE` és ismeretlen kód | még nincs vége | vár, a határidő után érvénytelen |

- **Határidő:** a leadáskori kezdés (`original_kickoff_at`) plusz a szelvényen tárolt `postponed_wait_hours` (48 óra).
- A határidő után kezdett meccs eredménye nem számít. Az időben lejátszott, de később letöltött eredmény igen.
- **Előrehozott meccs:** a változást csak a következő letöltés hozza el, addig a régi kezdésig lehet tippelni. Ha a szelvény a tényleges kezdéskor vagy utána érkezett, a tipp érvénytelen. Ez a meccs végén dől el, mert addig a forrás még javíthatja a kezdést.
- Határidő miatt csak akkor lesz érvénytelen a tipp, ha a forrás a határidő után is válaszolt (`synced_at`). Ha a forrás nem elérhető, a szelvény nyitva marad.
- A kódlista forrása két független kliens dokumentációja: [apisports](https://apisports.readthedocs.io/en/latest/sports-classes.html) és [api-sports-football-go](https://pkg.go.dev/github.com/pilflo/api-sports-football-go/api). A hivatalos oldal a fejlesztői környezetből nem volt olvasható, az első éles kulccsal ellenőrizni kell.

### `settle_tickets()`
- Az első rossz tippnél a szelvény vesztett; a többi tippje később is megkapja az eredményét.
- Nyeremény: tét × a bejött tippek oddsa, lefelé kerekítve, legfeljebb a szelvényen tárolt `payout_max`.
- A nyertes szelvény legalább a tétet és a szelvényen tárolt `min_profit` értéket (1) kapja. Ez csak akkor számít, ha érvénytelen tipp csökkentette az oddsot; leadáskor a legkisebb tét gondoskodik a nyereségről (`docs/data_model/tickets_table_doc.md`). A szabály előtt leadott szelvényen a `min_profit` 0.
- Ha minden tipp érvénytelen, a teljes tét visszajár.
- Egy szelvény tippjei, állapota, könyvelése és értesítése együtt sikerül vagy marad el. A hibás szelvény kimarad (`failed`), a többi lezárul, a következő futás újra próbálja.
- Ismételt vagy párhuzamos futás nem fizet kétszer. Lezárt szelvényt későbbi eredményjavítás nem nyit újra; ilyenkor az `admin_adjust_tippcoins()` használható.
- Ha a forrás egy már elszámolt meccs eredményét később üresre írja, a tárolt eredmény megmarad (`keep_decided_result()`), így a lezárt szelvényen és kihíváson továbbra is látszik.

### Riasztás
A `settlement_alerts` tábla sorolja fel azokat a meccseket, amelyeknek a várható vége (kezdés + 2 óra) után 6 órával, elhalasztottnál a határidő után 1 órával sincs elszámolható eredménye. Az új riasztás az adatbázis naplójába kerül, és ha a Vaultban van `settlement_alert_url`, oda is elmegy.

Teendő: ha a meccs tényleg elmaradt, a `fixtures.status` értékét `CANC`-ra állítva a tippek a következő futáskor érvénytelenek lesznek.

## 🧪 Tesztállapot
- `supabase/sql_checks/ticket_settlement_checks.sql`
- `scripts/check_db_concurrency.sh`: tíz egyszerre futó elszámolás
- `scripts/check_settlement.sh`: mintaadattal a leadástól a kifizetésig
- `supabase/functions/sync-fixtures/sync_test.ts`

## 📎 Kapcsolódások
- `docs/data_model/tickets_table_doc.md`
- `docs/data_model/coins_ledger_table_doc.md`
- `docs/data_model/user_events_table_doc.md`
- `docs/setup/fixtures_sync.md`

## Közös rész a kihívásokkal
A meccs eredményét a `match_result()` dönti el, a szelvény tippjét (`tip_result()`) és a kihívást (`docs/core_logic/challenges.md`) is ez alapján zárjuk. Az eredménykérés és a riasztás az `awaited_matches` nézetből dolgozik, amelyben mindkettő meccsei benne vannak.
