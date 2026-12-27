# Jelvények a profilon

## 🎯 Funkció
Tizenkét jelvény a találatokért, a feladatokért, a napi kérdés sorozataiért és a megnyert kihívásokért. Mindegyikért egyszeri XP jár, és a profilon látszik.

Nem cél: TippCoin-jutalom, csapatjelvény, kiemelt jelvény a ranglistán.

## 🧠 Fejlesztési részletek
A szabályok: `docs/core_logic/badges.md`. A kapcsoló (`badges_enabled`) alapból 0.

### Kockázat / rollback
A korábbi eredmények is számítanak, így bekapcsoláskor egyszerre több értesítés jöhet. Visszaállítás: a kapcsoló 0-ra állítása.

### DoD
- [ ] #1 Kikapcsolva nem készül jelvény, és az appban semmi nem látszik.
- [ ] #2 Egy jelvény egyszer jár, egyszeri XP-vel és egy értesítéssel.
- [ ] #3 A haladás a feladatokkal azonos szabályok szerint számol.
- [ ] #4 Más csak a megszerzett jelvényeket látja, privát profilnál azokat sem.

## 🧪 Tesztállapot
`supabase/sql_checks/badges_checks.sql`, `app/test/widget/badges_test.dart`, `app/test/widget/events_inbox_filter_test.dart`

## 🌍 Lokalizáció
`badge_…`, `badges_…`, `event_badge_…` kulcsok magyarul és angolul; a szerver csak kódot küld.

## 📎 Kapcsolódások
- `canvases/game/daily_question.md`
