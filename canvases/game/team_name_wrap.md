# A csapatnév ne törjön szó közben

## 🎯 Funkció
Az eredménykártyán a csapatnevek mind a hat kinézetben olvashatók, szó közbeni törés nélkül.

Nem cél: Más képernyők csapatnevei.

## 🧠 Fejlesztési részletek
- Az eredmény a két név közül a nevek alá került, így mindkét névnek nagyobb hely jut.
- A hosszú szó mindkét nevet egyformán kisebbíti, legfeljebb a méret 55%-áig; ennél hosszabb szó még törhet.

### Kockázat / rollback
Csak a csapat oldalának kártyája változik. Visszaállítás: a commit visszavonása.

### DoD
- [ ] #1 360 képpont széles kijelzőn egyik kinézet sem tör szót a csapatnévben.

## 🧪 Tesztállapot
`app/test/widget/teams_test.dart`

## 🌍 Lokalizáció
Nincs új szöveg.

## 📎 Kapcsolódások
- `docs/core_logic/teams.md`
