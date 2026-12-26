# XP, szintek és feladatok, szerveroldal

## 🎯 Funkció
Napi és heti feladatok, amelyekért XP jár, az XP pedig szintet ad. Mindent a szerver számol.

Nem cél: Feladatkártya és szint a képernyőn, avatar vagy keret feloldása, jelvények, csapatfeladat.

## 🧠 Fejlesztési részletek
- Szabályok és válaszok: `docs/core_logic/xp_and_tasks.md`.
- A haladás mindig a szelvényekből számolódik újra, nincs külön számláló.
- Az appban csak a `task_completed` esemény szövege készül el, hogy a felhasználó ne nyers kódot lásson.

### Kockázat / rollback
Új táblák és ütemezett feladatok; a szelvényleadáshoz és az elszámoláshoz nem nyúl. A két ütemezett feladat leállításával a jóváírás megáll. A `get_profile` új `level` mezőt kap.

### DoD
- [ ] #1 Az app nem tud XP-t írni, a napló sorai véglegesek.
- [ ] #2 Újrafuttatott elszámolás és jóváírás nem ad kétszer XP-t vagy értesítést.
- [ ] #3 Mindenki ugyanazt a napi és heti 3-3 feladatot kapja, és mindegyik sorra kerül.
- [ ] #4 Tét és szelvényszám nem hoz XP-t, a minden kimenetelt lefedő tipp sem.
- [ ] #5 Az éjfél után érkező eredmény a meccs napjába számít.
- [ ] #6 A szint a profil láthatóságát követi, a teljesítés szövege olvasható.

## 🧪 Tesztállapot
`supabase/sql_checks/xp_and_tasks_checks.sql`, `app/test/widget/events_inbox_filter_test.dart`

## 🌍 Lokalizáció
Új kulcsok (EN + HU): `event_task_completed_title`, `event_task_completed_body`. A feladatok szövege az adatbázisban van, két nyelven.

## 📎 Kapcsolódások
- `docs/core_logic/leaderboard.md`
- `docs/core_logic/ticket_settlement.md`
