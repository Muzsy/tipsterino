# Győzd le a gépet

## 🎯 Funkció
Heti 5 meccs az API-Football előrejelzése ellen, barát nélkül is játszható. A győzelem XP-t ér.

Nem cél: TippCoin-tét, a gép tippjének megmutatása kezdés előtt, ranglista.

## 🧠 Fejlesztési részletek
A szabályok: `docs/core_logic/machine.md`. A kapcsoló (`machine_enabled`) alapból 0. A meccsek kiválasztása közös függvénybe került a csapatmeccsével (`week_fixtures()`).

### Kockázat / rollback
Az `open_team_round()` átíródott a közös kiválasztásra, a viselkedése nem változott. Visszaállítás: a kapcsoló 0-ra állítása.

### DoD
- [ ] #1 Kikapcsolva nem indul forduló, és az appban semmi nem látszik.
- [ ] #2 Hetente egy forduló indul, rögzített oddsokkal.
- [ ] #3 A gép tippje csak a kezdés után látszik, és a zárás után nem változik.
- [ ] #4 A forduló egyszer zárul le, a győztes egyszer kap XP-t.
- [ ] #5 Előrejelzés nélkül is van ellenfél.

## 🧪 Tesztállapot
`supabase/sql_checks/machine_checks.sql`, `supabase/sql_checks/team_matches_checks.sql`, `app/test/widget/machine_test.dart`, `supabase/functions/sync-fixtures/match_data_test.ts`

## 🌍 Lokalizáció
`machine_…` és `event_machine_body` kulcsok magyarul és angolul.

## 📎 Kapcsolódások
- `docs/core_logic/challenges.md`, `docs/core_logic/teams.md`
