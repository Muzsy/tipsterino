# Meccsek és oddsok betöltése

## 🎯 Funkció
A `sync-fixtures` cron feladat 30 percenként elindítja az azonos nevű Edge Functiont, amely letölti a következő hét meccseit, és `odds_refresh_minutes` percenként (120) az 1X2 oddsaikat. A `sync-results` 5 percenként ugyanezt a függvényt hívja `{"task": "results"}` törzzsel, és azoknak az esedékes meccseknek az eredményét kéri le, amelyekre nyitott tipp vár.

A `sync-match-data` a meccsrészleteket, a tabellákat és a csapatcímereket tölti le, ha be vannak kapcsolva: `docs/core_logic/match_data.md`.

## 🧠 Fejlesztési részletek
### Helyi használat, API-kulcs nélkül
```bash
cp supabase/functions/.env.example supabase/functions/.env
./scripts/supabase.sh stop && ./scripts/supabase.sh start   # a titkokat induláskor olvassa be
./scripts/sync_fixtures.sh
```
A minta beállítással (`API_FOOTBALL_SAMPLE=true`) kitalált párosítások és oddsok jönnek, valódi API-hívás nélkül. Az eredmények is kitaláltak, köztük hosszabbításos, elmaradt és elhalasztott meccs is van. A `sync_fixtures.sh` a helyi ütemezést is bekapcsolja.

### Helyi használat, ingyenes API-kulccsal
A `supabase/functions/.env` tartalma ilyenkor:
```
API_FOOTBALL_KEY=<kulcs>
API_FOOTBALL_PLAN=free
FIXTURES_SYNC_SECRET=<tetszőleges szöveg>
```
Utána a stack újraindítása és a `./scripts/sync_fixtures.sh` ugyanaz. Az ingyenes csomag korlátai (2026-12-25-én mérve):
- Csak a tegnapi, a mai és a holnapi (UTC) meccseket adja, ezért a lista két napra szól.
- Napi 100, percenként 10 kérés. A függvény 6,5 másodpercenként kérdez, futásonként legfeljebb 14-szer, a helyi ütemezés pedig 6 óránkénti: naponta legfeljebb kb. 60 kérés, a többi az eredményeké. A `sync_fixtures.sh` minden kézi futtatása is ebből fogy.
- Odds futásonként legfeljebb 12 meccshez jön, a többinél „Nincs odds” látszik.
- A tegnapinál régebbi vagy a holnapnál későbbre halasztott meccs állapota nem kérhető le. Az ilyen meccs tippje nem záródik le magától, mert az elszámolás csak a 48 óra után kapott válasz alapján érvénytelenít. Ilyenkor a `settlement_alerts` jelez, és a `fixtures.status` kézzel `CANC`-ra állítható. A Pro csomaggal ez a korlát megszűnik.

Pro csomagra váltáskor az `API_FOOTBALL_PLAN` sort törölni kell. A 6 óránkénti ütemezés csak a helyi adatbázisba kerül be; az éles szerveren ne használj ingyenes kulcsot, mert ott 30 percenként fut.

### Titkok
| Hol | Név | Tartalom |
| --- | --- | --- |
| Edge Function | `API_FOOTBALL_KEY` | API-Football kulcs |
| Edge Function | `API_FOOTBALL_PLAN` | `free` az ingyenes csomagnál, különben hiányzik |
| Edge Function | `API_FOOTBALL_SAMPLE` | `true` esetén mintaadat; kulccsal együtt hibát ad |
| Edge Function | `FIXTURES_SYNC_SECRET` | közös jelszó az ütemezővel |
| Vault | `fixtures_sync_url` | a függvény címe |
| Vault | `fixtures_sync_secret` | ugyanaz a közös jelszó |
| Vault | `settlement_alert_url` | nem kötelező: ide megy a riasztás (Slack- vagy Discord-webhook) |

A szerveren a függvény titkai az `.env.functions` fájlban vannak, a két Vault-értéket a `./scripts/vps_release.sh` írja be (`docs/setup/vps_supabase.md`). Amíg a két Vault-érték hiányzik, az ütemezett feladat nem csinál semmit.

### Kérések száma
Futásonként 8 meccskérés (naponta egy), és 20 áthelyezett meccsenként egy kérés. Ez a bajnokságok számától független, naponta kb. 400. Az odds bajnokságonként 1–4 oldal, kétóránként: 21 bajnoksággal naponta kb. 600 (becslés). Az adatok (`match_data.md`) ehhez jönnek hozzá. A próbaoldal és az éles oldal ugyanazt a napi keretet használja.

Az esedékes bajnokságokat a `leagues_due_for_odds()` adja meg. Sikertelen letöltés után a bajnokság a következő futásban, 30 perc múlva újra sorra kerül. Az `odds_refresh_minutes` maradjon jóval az `odds_stale_hours` alatt, különben két letöltés között leáll a fogadás. Az eredménykérés csak nyitott tippre váró meccsnél fut: kezdési időpontonként jellemzően 1–3, elhalasztott meccsnél a 48 óra alatt kb. 35. A Pro csomag 7500-at enged, az ingyenes 100-hoz a fenti `free` beállítás kell.

### Kevés meccses napok
Kapcsoló: `fill_days_below`, alapból 0 (kikapcsolva), javasolt érték 8. Ha a következő 3 nap (magyar idő szerint) valamelyikén ennél kevesebb oddsos meccs van, a függvény a tartalék bajnokságokból (`leagues.is_reserve`) tölti fel, `sort_order` szerint:
- Egy tartalék bajnokság aznapi összes olyan meccse bekerül, amelynek van oddsa és legalább egy óra múlva kezdődik, ezért a nap a küszöb fölé is mehet. Az oddsos meccsek számolása és a feltöltés a rendes bajnokságok letöltése után jön.
- Ami egyszer kikerült, a kezdésig kint marad és frissül, akkor is, ha a nap később betelik vagy a kapcsoló 0 lesz.
- Ha a futásban bármilyen hiba volt, nem tölt fel: ilyenkor nem tudni, tényleg kevés-e a meccs.
- A meccslista minden bajnokságot hoz, ezért csak a tartalékok oddsa új hívás, bajnokságonként 1–4 oldal. Becslés: naponta legfeljebb pár száz.
- A migráció és a függvény együtt menjen ki. A régi függvény a tartalék bajnokságok minden meccsét eltárolná, ezért ne egész vagy fél órakor adjuk ki.

### Kérések üteme
A Pro csomag [másodpercenként 5 kérést](https://www.api-football.com/news/post/how-ratelimit-works) enged (percenként 300), és a túl sűrű kérést „Too many requests” hibával utasítja el. A próbaoldal és az éles oldal ezen is osztozik, ezért:
- Egy futás fél másodpercenként kérdez. Egy teljes meccs- és oddsletöltés így kb. fél perc.
- Az elutasított kérést 3, majd 10 másodperc múlva megismétli, véletlen ráhagyással. Ha ez sem segít, a futás hátralévő részében már nem vár, mert a szolgáltató a makacs túllépésért letilthatja a kulcsot.
- Az éles példány máskor tölt le, mint a próbaoldal. Az időpontokat a `scripts/live_schedule.sql` állítja be minden `eles` kiadáskor. Új letöltő feladatot ide is fel kell venni; ezt a `live_schedule_checks.sql` jelzi.

### Hibakezelés
- Egy sikertelen nap vagy bajnokság nem állítja meg a többit; a válasz ilyenkor 502, a részletek a függvény naplójában vannak.
- Sikertelen letöltéskor a meglévő adatok maradnak, az oddsok pedig az utolsó sikeres letöltés után `odds_stale_hours` órával elavulnak. A meccs kártyáján látható „Odds frissítve” idő a forrásé, ettől függetlenül lehet többnapos.
- A napjáról eltűnt meccset a függvény azonosító alapján újra lekéri, így a messzebbre halasztott meccs kezdése is frissül.

## 🧪 Tesztállapot
- `./scripts/check_functions.sh` (Deno kell hozzá)
- `CI - DB`: a teljes út mintaadattal, a cron függvényétől az appig
- `./scripts/sync_fixtures.sh results`: az eredmények lekérése kézzel
- `./scripts/check_settlement.sh`: szelvények a leadástól a kifizetésig

## 📎 Kapcsolódások
- `docs/data_model/fixtures_and_odds_table_doc.md`
- `docs/setup/secret_management.md`
