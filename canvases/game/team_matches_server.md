# Heti csapatmeccs, szerveroldal

## 🎯 Funkció
Hetente egy meccs minden csapatnak: közös meccsek, egyéni tippek, a tippelők átlaga az eredmény.

Nem cél: Csapatchat, képernyők, csapatok ranglistája.

## 🧠 Fejlesztési részletek
- Szabályok és válaszok: `docs/core_logic/teams.md`.
- A meccsek eredményét a szelvényekkel közös `match_result()` dönti el.

### Kockázat / rollback
Az `awaited_matches`, a `team_to_json`, a `last_active_at` és a `next_captain` átíródik; a meglévő tesztek fedik. `teams_enabled` = 0 mellett nem indul forduló.

### DoD
- [ ] #1 A forduló a kapcsoló bekapcsolása után, a leírt időben és meccsekkel indul, hetente egyszer.
- [ ] #2 Más tippje a kezdés előtt semelyik válaszban nem látszik.
- [ ] #3 A csapat eredménye a tippelők átlaga, legalább hárommal osztva; pár nélkül is van ellenfél.
- [ ] #4 Csapatváltással nem lehet egy fordulóban két csapatnak tippelni.
- [ ] #5 Az XP egyszer jár, TippCoin nem mozog.

## 🧪 Tesztállapot
`supabase/sql_checks/team_matches_checks.sql`

## 🌍 Lokalizáció
Nincs új kulcs, a képernyők külön feladatban jönnek.

## 📎 Kapcsolódások
- `docs/core_logic/teams.md`
