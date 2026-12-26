# Baráti csapatok, szerveroldal

## 🎯 Funkció
Csapat alapítása, meghívó, kilépés és a kapitány jogai, egy alapból kikapcsolt kapcsoló mögött.

Nem cél: Heti csapatmeccs, csapatchat, képernyők.

## 🧠 Fejlesztési részletek
- Szabályok és válaszok: `docs/core_logic/teams.md`.
- A meghívókódok táblája `team` típust kap; a link oldala és a regisztráció mindkét típust kezeli.

### Kockázat / rollback
A `get_invite` és a `redeem_invite_on_confirmation` átíródik; a barátmeghívót a meglévő `invites_checks.sql` fedi. Leállítás: `teams_enabled` = 0.

### DoD
- [ ] #1 Kikapcsolva semmilyen csapatfüggvény nem működik, és ez az alapállapot.
- [ ] #2 Egy felhasználó egyszerre egy csapat tagja, a csapat nem lép túl a legnagyobb létszámon.
- [ ] #3 Csak a kapitány kezeli a csapatot, és mindig van kapitány.
- [ ] #4 Letiltott és eltávolított felhasználó a link alapján nem jut be, és nem tudja meg az okát.
- [ ] #5 A barátmeghívó változatlan.

## 🧪 Tesztállapot
`supabase/sql_checks/teams_checks.sql`

## 🌍 Lokalizáció
Nincs új kulcs, a képernyők külön feladatban jönnek.

## 📎 Kapcsolódások
- `docs/core_logic/teams.md`
