# Baráti csapatok, képernyők

## 🎯 Funkció
Csapat alapítása, meghívó, heti tippek és a tagok kezelése az appban, kikapcsolt állapotban láthatatlanul.

Nem cél: Csapatchat képernyője, jogi szövegek.

## 🧠 Fejlesztési részletek
- A képernyők listája: `docs/core_logic/teams.md`.
- A meghívó oldala és a linkküldő nézet közös a barátmeghívóval.

### Kockázat / rollback
A meghívó oldala és az értesítések átíródnak; az `invites_test.dart` és a `notices_test.dart` fedi. Leállítás: `teams_enabled` = 0.

### DoD
- [ ] #1 Kikapcsolva a főoldalon, a profilon és a `/team` oldalon sem használható semmi a csapatokból.
- [ ] #2 Alapítás, átnevezés, átadás, eltávolítás, kilépés és meghívás működik, a kapitány jogai csak neki látszanak.
- [ ] #3 Tippelni csak minden meccsre együtt lehet, a kezdés után mindenki tippje és pontja látszik.
- [ ] #4 A csapatmeghívó vendégnek és tagnak is a csapatba vezet.
- [ ] #5 A csapat hírei jelzést adnak, és a csapat oldala olvassa el őket.

## 🧪 Tesztállapot
`app/test/widget/teams_test.dart`, `app/test/widget/notices_test.dart`

## 🌍 Lokalizáció
Új `teams_*`, `event_team_body` és `safety_report_team` kulcsok magyarul és angolul.

## 📎 Kapcsolódások
- `docs/core_logic/teams.md`
