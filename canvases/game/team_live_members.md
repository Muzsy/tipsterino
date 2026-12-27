# Az új csapattag újratöltés nélkül is megjelenik

## 🎯 Funkció
Ha valaki belép a csapatba vagy kilép, a többi tag nyitott appjában is frissül a csapat.

Nem cél: Szerveroldali változás.

## 🧠 Fejlesztési részletek
- A `teamProvider` egyszer töltődött be, és a nyitott app életben tartotta.
- A be- és kilépés bejegyzést ír a `team_messages` táblába, ennek realtime jelzése eddig csak a chatet és az olvasatlan számot frissítette.

### Kockázat / rollback
Minden csapatüzenet után a csapat és a látszó heti meccs is újra lekérdeződik; legfeljebb 10 fős csapatnál ez kevés. Visszaállítás: a commit visszavonása.

### DoD
- [ ] #1 Az új tag a nyitott Tagok oldalon megjelenik, felugró jelzés nélkül.

## 🧪 Tesztállapot
`app/test/widget/teams_test.dart`

## 🌍 Lokalizáció
Nincs új szöveg.

## 📎 Kapcsolódások
- `docs/core_logic/teams.md`
