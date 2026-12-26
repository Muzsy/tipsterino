# Csapatchat, képernyő

## 🎯 Funkció
A csapat tagjai az appban írhatnak egymásnak, és ott látják a csapatmeccs híreit.

Nem cél: Push értesítés, képküldés, jogi szövegek.

## 🧠 Fejlesztési részletek
- A kétszemélyes chat szövegmezője közös elem lett (`MessageInputBar`).
- A realtime jelzésre mindig a legutóbbi 50 bejegyzés töltődik újra, a régebbiek görgetésre jönnek.

### Kockázat / rollback
A kétszemélyes chat szövegmezője külön fájlba került, viselkedése nem változott (`chat_screen_test.dart`). Leállítás: `teams_enabled` = 0.

### DoD
- [ ] #1 Az üzenetek, a törölt üzenet helye és a csapathírek olvashatók, a régebbiek görgetésre betöltődnek.
- [ ] #2 Az el nem küldött üzenet a mezőben marad, és látszik az oka.
- [ ] #3 Üzenetet a kapitány törölhet, bárki jelenthet.
- [ ] #4 Az olvasatlan üzenet számmal és felugró jelzéssel látszik, a megnyitott chatben nem.

## 🧪 Tesztállapot
`app/test/widget/teams_test.dart`

## 🌍 Lokalizáció
Új `teams_chat*` és `notice_team_message` kulcsok magyarul és angolul.

## 📎 Kapcsolódások
- `docs/core_logic/teams.md`
