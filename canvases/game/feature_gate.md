# Kikapcsolt oldalak közvetlen címről

## 🎯 Funkció
Kikapcsolt funkció oldala közvetlen címről sem nyílik meg, hanem a meccslistára vagy a kezdőlapra visz.

Nem cél: a csapatok oldalainak módosítása, ott külön üzenet jelenik meg (`TeamsGate`).

## 🧠 Fejlesztési részletek
A közös `FeatureGate` megnézi a szerver kapcsolóját, és addig nem építi fel az oldalt, így adatot sem kér le. A barátok tippjeinek saját megoldása is erre vált.

### Kockázat / rollback
Ha a beállítások nem töltődnek be, az oldal hibát és „Újra” gombot mutat. Visszaállítás: a PR visszavonása.

### DoD
- [ ] #1 Kikapcsolva a meccs és a bajnokság oldala a meccslistára visz.
- [ ] #2 Kikapcsolva a „Győzd le a gépet” és a barátok tippjei a kezdőlapra visznek.
- [ ] #3 Bekapcsolva mindegyik oldal közvetlen címről is megnyílik.

## 🧪 Tesztállapot
`app/test/widget/league_test.dart`, `match_page_test.dart`, `machine_test.dart`, `match_feed_test.dart`

## 🌍 Lokalizáció
Nincs új szöveg.

## 📎 Kapcsolódások
- `docs/core_logic/match_data.md`, `docs/core_logic/machine.md`, `docs/core_logic/match_feed.md`
