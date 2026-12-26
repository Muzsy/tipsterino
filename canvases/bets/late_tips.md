# Kezdés után érkezett tippek

## 🎯 Funkció
Ha egy meccset előrehoznak, a szerver ezt csak a következő letöltéskor tudja meg, addig a régi kezdésig fogad el tippet. Az ilyen, már futó meccsre leadott tipp ne nyerhessen és ne veszíthessen.

Nem cél: a letöltés sűrítése, a tippelés zárásának módosítása.

## 🧠 Fejlesztési részletek
### Megoldás
- A `tip_result()` a meccs végén összeveti a tényleges kezdést a szelvény beérkezésével. Ha a szelvény nem előbb érkezett, a tipp érvénytelen.
- Csak a meccs végén dönt, mert addig a forrás még javíthatja a kezdést, a lezárt tipp viszont nem nyílik újra.

### Kockázat / rollback
Ha a forrás nem írja át a kezdést, a késői tipp nem ismerhető fel. Visszavonás: új migráció az előző függvénnyel.

### DoD
- [ ] #1 A meccs tényleges kezdésekor vagy utána beérkezett tipp a meccs végén érvénytelen, 1,00-s oddsszal.
- [ ] #2 A kezdés előtt beérkezett tipp elszámolása nem változik.
- [ ] #3 A szabály benne van az ÁSZF-ben és az elszámolás leírásában.

## 🧪 Tesztállapot
- `supabase/sql_checks/ticket_settlement_checks.sql`

## 🌍 Lokalizáció
Új szöveg az appban nincs, a tipp a meglévő „Érvénytelen” állapotot kapja.

## 📎 Kapcsolódások
- `docs/core_logic/ticket_settlement.md`
