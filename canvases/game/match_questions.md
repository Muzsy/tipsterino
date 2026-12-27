# Meccskérdések

## 🎯 Funkció
Kérdések a kihívás és a csapatmeccs meccseiről; a helyes válasz pontot ad a tippek pontjához.

Nem cél: gólszerzős kérdés, külön jutalom, TippCoin-tét.

## 🧠 Fejlesztési részletek
A szabályok: `docs/core_logic/match_questions.md`. A kapcsoló (`match_questions`) alapból 0. A kérdésfajták és a válaszgombok közösek a napi kérdéssel.

### Kockázat / rollback
A kihívás és a csapatmeccs pontszámítása és lezárása átíródott, kérdés nélkül az eredménye nem változott. Visszaállítás: a kapcsoló 0-ra állítása.

### DoD
- [ ] #1 Kikapcsolva nem készül kérdés, és az appban semmi nem látszik.
- [ ] #2 Bekapcsolva az új kihívás és forduló különböző meccsekről kap kérdéseket.
- [ ] #3 A válasz a zárásig módosítható, a baráté csak a kezdés után látszik.
- [ ] #4 A helyes válasz egyszer ad pontot, az érvénytelen kérdés nem ad.

## 🧪 Tesztállapot
`supabase/sql_checks/match_questions_checks.sql`, `supabase/sql_checks/challenges_checks.sql`, `supabase/sql_checks/team_matches_checks.sql`, `app/test/widget/challenges_test.dart`, `app/test/widget/teams_test.dart`

## 🌍 Lokalizáció
`match_questions_…` kulcsok magyarul és angolul.

## 📎 Kapcsolódások
- `docs/core_logic/challenges.md`, `docs/core_logic/teams.md`, `docs/core_logic/daily_question.md`
