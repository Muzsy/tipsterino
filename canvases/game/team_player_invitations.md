# Játékos meghívása a csapatba az appban

## 🎯 Funkció
Barát egy gombbal, bárki más felhasználónévre keresve meghívható a csapatba; a meghívott a harang alatt vagy a csapat oldalán válaszol.

Nem cél: Jogi szövegek (közös tervezetben, külön jóváhagyással), push értesítés, csapatok keresése.

## 🧠 Fejlesztési részletek
- A meghívást kérő és válaszoló függvények a szerveren vannak, a tábla csak jelzést ad a meghívottnak.
- Nem barátból naponta 10 hívható, elutasítás után 7 napig nincs újabb meghívás, 30 nap után lejár.
- Az elutasítás nem derül ki a csapatnak.
- A meghívólink a lap végére került, annak, akinek még nincs fiókja. A regisztráció megerősítése után az app a csapat oldalán folytatódik.

### Kockázat / rollback
Új migráció; a csapatok kapcsolója mögött van. Visszaállítás: a commit visszavonása és a tábla eldobása.

### DoD
- [ ] #1 Barát egy koppintással meghívható, más játékos név szerint megtalálható.
- [ ] #2 A meghívott jelzést kap, és egy koppintással válaszol.
- [ ] #3 Tiltás, napi korlát és elutasítás utáni szünet érvényesül.
- [ ] #4 A linkről regisztráló a csapatához jut.

## 🧪 Tesztállapot
`app/test/widget/teams_test.dart`, `app/test/widget/notices_test.dart`, `supabase/sql_checks/team_invitations_checks.sql`

## 🌍 Lokalizáció
Új `teams_invit…` szövegek magyarul és angolul.

## 📎 Kapcsolódások
- `docs/core_logic/teams.md`
