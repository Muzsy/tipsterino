# Meccsek és oddsok betöltése

## 🎯 Funkció
A `sync-fixtures` cron feladat 30 percenként elindítja az azonos nevű Edge Functiont, amely letölti a következő hét meccseit és 1X2 oddsait. A `sync-results` 5 percenként ugyanezt a függvényt hívja `{"task": "results"}` törzzsel, és azoknak az esedékes meccseknek az eredményét kéri le, amelyekre nyitott tipp vár.

## 🧠 Fejlesztési részletek
### Helyi használat, API-kulcs nélkül
```bash
cp supabase/functions/.env.example supabase/functions/.env
./scripts/supabase.sh stop && ./scripts/supabase.sh start   # a titkokat induláskor olvassa be
./scripts/sync_fixtures.sh
```
A minta beállítással (`API_FOOTBALL_SAMPLE=true`) kitalált párosítások és oddsok jönnek, valódi API-hívás nélkül. Az eredmények is kitaláltak, köztük hosszabbításos, elmaradt és elhalasztott meccs is van. A `sync_fixtures.sh` a helyi ütemezést is bekapcsolja.

### Titkok
| Hol | Név | Tartalom |
| --- | --- | --- |
| Edge Function | `API_FOOTBALL_KEY` | API-Football kulcs |
| Edge Function | `API_FOOTBALL_SAMPLE` | `true` esetén mintaadat; kulccsal együtt hibát ad |
| Edge Function | `FIXTURES_SYNC_SECRET` | közös jelszó az ütemezővel |
| Vault | `fixtures_sync_url` | a függvény címe |
| Vault | `fixtures_sync_secret` | ugyanaz a közös jelszó |
| Vault | `settlement_alert_url` | nem kötelező: ide megy a riasztás (Slack- vagy Discord-webhook) |

Távoli projektnél a függvény titkai `supabase secrets set` paranccsal, a Vault-értékek a kezelőfelületen állíthatók be. Amíg a két Vault-érték hiányzik, az ütemezett feladat nem csinál semmit.

### Kérések száma
Futásonként 8 meccskérés (naponta egy), bajnokságonként nagyjából 1–3 oldal odds, és 20 áthelyezett meccsenként egy kérés. Hét bajnoksággal ez legfeljebb kb. 30, naponta kb. 1400. Az eredménykérés csak nyitott tippre váró meccsnél fut: kezdési időpontonként jellemzően 1–3, elhalasztott meccsnél a 48 óra alatt kb. 35. A Pro csomag 7500-at enged, az ingyenes 100 nem elég.

### Hibakezelés
- Egy sikertelen nap vagy bajnokság nem állítja meg a többit; a válasz ilyenkor 502, a részletek a függvény naplójában vannak.
- Sikertelen letöltéskor a meglévő adatok maradnak, az oddsok pedig maguktól elavulnak.
- A napjáról eltűnt meccset a függvény azonosító alapján újra lekéri, így a messzebbre halasztott meccs kezdése is frissül.

## 🧪 Tesztállapot
- `./scripts/check_functions.sh` (Deno kell hozzá)
- `CI - DB`: a teljes út mintaadattal, a cron függvényétől az appig
- `./scripts/sync_fixtures.sh results`: az eredmények lekérése kézzel
- `./scripts/check_settlement.sh`: szelvények a leadástól a kifizetésig

## 📎 Kapcsolódások
- `docs/data_model/fixtures_and_odds_table_doc.md`
- `docs/setup/secret_management.md`
