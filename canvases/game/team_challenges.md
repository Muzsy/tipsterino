# Csapatok kihívása listából

## 🎯 Funkció
Egy csapat listából választhatja ki, kivel játssza a következő heti csapatmeccset.

Nem cél: Második heti csapatmeccs, név szerinti keresés, bezárt oldalas értesítés, jogi szövegek (külön PR, Ákos jóváhagyása után).

## 🧠 Fejlesztési részletek
- Ákos döntései (2026-12-29): lista kell, nem kereső; bármelyik tag kihívhat és elfogadhat; a szabályokra: „mehet”.
- A kihívás a következő forduló ellenfelét dönti el, enélkül a rendszer párosít, mint eddig.
- Idegen csak a csapat nevét, címerét, létszámát és mérlegét látja.

### Kockázat / rollback
A `pair_teams()` változott: kikapcsolva a párosítás a régi. Visszaállítás: `team_challenges_enabled` = 0.

### DoD
- [ ] #1 A listán csak a kihívható csapatok vannak, tagok nélkül.
- [ ] #2 Egy csapatnak egy elfogadott ellenfele lehet, és a forduló őket párosítja.
- [ ] #3 A tag kihívhat, válaszolhat, és látja a következő ellenfelet.
- [ ] #4 Kikapcsolva semmi nem látszik és nem működik.

## 🧪 Tesztállapot
`supabase/sql_checks/team_challenges_checks.sql`, `app/test/widget/teams_test.dart`, `app/test/widget/notices_test.dart`

## 🌍 Lokalizáció
Új `teams_rival_…` és `teams_chat_challenge_…` szövegek magyarul és angolul; az `event_team_body` új kódjai.

## 📎 Kapcsolódások
- `docs/core_logic/teams.md`
