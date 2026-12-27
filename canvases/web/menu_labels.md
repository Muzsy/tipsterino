# Az alsó menü feliratai egy sorban

## 🎯 Funkció
Keskeny telefonon a „Szelvények” felirat két sorba tört.

## 🧠 Fejlesztési részletek
Az `OneLineLabels` megméri a feliratokat, és a leghosszabbhoz igazítva együtt kicsinyíti őket.

### Kockázat / rollback
Nagyon hosszú szónál a felirat apró lesz, ezért fordításkor rövid szó kell. Visszavonás: a PR visszafordítása.

### DoD
- [ ] #1 320 képpont szélesen minden felirat egy sorban van mind a hat kinézetben, kijelölve is.
- [ ] #2 Hosszabb, idegen nyelvű felirattal és nagyított betűmérettel is.
- [ ] #3 Ahol elfér, a betűméret nem változik.

## 🧪 Tesztállapot
Widgettesztek, képernyőképek.

## 🌍 Lokalizáció
Nincs új kulcs.

## 📎 Kapcsolódások
- `docs/architect/style_guide.md`
