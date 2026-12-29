# A nyitott csapatchat mindig magától frissül

## 🎯 Funkció
Mások új üzenetei újratöltés nélkül megjelennek a nyitott csapatchatben, akkor is, ha az élő kapcsolat megszakadt.

Nem cél: A baráti beszélgetés lekérdezése, szerverbeállítások.

## 🧠 Fejlesztési részletek
- A Realtime kliens végleg feladta, ha a szerver lezárta vagy elutasította a feliratkozást. Ilyenkor most 10 másodpercen belül új nyílik.
- A nyitott csapatchat 5 másodpercenként jelzés nélkül is lekérdez.

### Kockázat / rollback
Nyitott csapatchatenként 5 másodpercenként egy lekérdezés. Visszaállítás: a commit visszavonása.

### DoD
- [ ] #1 Lezárt vagy elutasított feliratkozás helyett új nyílik.
- [ ] #2 A nyitott csapatchat jelzés nélkül is frissül.

## 🧪 Tesztállapot
`app/test/unit/live_query_test.dart`

## 🌍 Lokalizáció
Nincs új szöveg.

## 📎 Kapcsolódások
- `docs/core_logic/teams.md`
