# Meccsbetöltés ingyenes API-Football-kulccsal

## 🎯 Funkció
A helyi teszteléshez a `sync-fixtures` az ingyenes API-Football-csomaggal is betölti a meccseket és az oddsokat, a napi 100 híváson belül.

Nem cél: éles használat ingyenes kulccsal, eredmények és elszámolás.

## 🧠 Fejlesztési részletek
### Megoldás
- `API_FOOTBALL_PLAN=free` esetén a `FreePlanSource` kérdez: csak tegnap, ma és holnap (UTC), 6,5 másodpercenként, futásonként legfeljebb 14-szer. Az oddsokat meccsenként kéri.
- A `sync_fixtures.sh` ilyenkor 6 óránkénti helyi ütemezést állít be.
- A beállítás nélkül minden marad a Pro csomaghoz írt módon.

### Kockázat / rollback
A korlátok 2026-12-25-i mérésből származnak, a szolgáltató változtathat rajtuk. Visszaállítás: az `API_FOOTBALL_PLAN` sor törlése és a `sync_fixtures.sh` futtatása.

### DoD
- [x] #1 Csak az ingyenes csomagban engedett kérések mennek ki.
- [x] #2 Egy futás legfeljebb 14 kérés, percenként 10 alatt.
- [x] #3 A helyi ütemezés belefér a napi 100 kérésbe.
- [x] #4 A Pro csomag működése nem változik.

## 🧪 Tesztállapot
Deno-tesztek (`free_plan_source_test.ts`).

## 🌍 Lokalizáció
Nincs új szöveg.

## 📎 Kapcsolódások
- `docs/setup/fixtures_sync.md`
