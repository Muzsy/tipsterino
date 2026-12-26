# Csapatchat, szerveroldal

## 🎯 Funkció
A csapat tagjai egymásnak írhatnak, és a chatben látják, mi történt a csapattal.

Nem cél: Képernyők, push értesítés, képküldés.

## 🧠 Fejlesztési részletek
- Szabályok és válaszok: `docs/core_logic/teams.md`.
- A realtime csak jelzést küld, a tartalmat egyetlen függvény adja ki.

### Kockázat / rollback
A `report_content` átíródik; a meglévő céltípusokat a `blocks_and_reports_checks.sql` fedi. Leállítás: `teams_enabled` = 0.

### DoD
- [ ] #1 Csak a mostani tag olvas és ír, a csatlakozása óta írt üzeneteket látja.
- [ ] #2 A tábla közvetlenül nem adja ki az üzenetek szövegét.
- [ ] #3 Letiltott pár nem látja egymás üzeneteit.
- [ ] #4 Az üzenet és a csapatnév jelenthető, a kapitány törölhet üzenetet.
- [ ] #5 A forduló, a meccsek és a végeredmény megjelenik a chatben.

## 🧪 Tesztállapot
`supabase/sql_checks/team_chat_checks.sql`

## 🌍 Lokalizáció
Nincs új kulcs, a képernyők külön feladatban jönnek.

## 📎 Kapcsolódások
- `docs/core_logic/teams.md`
