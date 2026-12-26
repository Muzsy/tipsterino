# Baráti kihívás, szerveroldal

## 🎯 Funkció
Két barát ugyanarra a 3–5 meccsre tippel, tét nélkül. A több pont nyer, a győztes XP-t kap.

Nem cél: Képernyők, csapatkihívás, nyilvános kihívás.

## 🧠 Fejlesztési részletek
- Szabályok és válaszok: `docs/core_logic/challenges.md`.
- A `tip_result` közös része a `match_result` függvénybe kerül, a szelvény szabályai nem változnak.
- Az eredménykérés és a riasztás a kihívások meccseit is figyeli.

### Kockázat / rollback
A `tip_result`, a `fixtures_due_for_result` és az `update_settlement_alerts` átíródik; ezeket a szelvények meglévő ellenőrzései fedik. A `settle-challenges` ütemezett feladat leállításával a kihívások nyitva maradnak, a szelvények nem érintettek.

### DoD
- [ ] #1 A másik fél tippje a kezdés előtt semmilyen kéréssel nem olvasható ki.
- [ ] #2 A kihívás a meccsek eredményéből magától lezárul, és egyszer ad XP-t.
- [ ] #3 Az odds létrehozáskor rögzül, az érvénytelen meccs 0 pont.
- [ ] #4 A zárás után nem lehet elfogadni vagy módosítani, a válasz nélküli kihívás lejár.
- [ ] #5 Tiltás és fióktörlés a nyitott kihívást megszünteti.
- [ ] #6 A szelvények elszámolása változatlan.

## 🧪 Tesztállapot
`supabase/sql_checks/challenges_checks.sql`, `scripts/check_settlement.sh`, `app/test/widget/events_inbox_filter_test.dart`

## 🌍 Lokalizáció
Új kulcsok (EN + HU): `event_challenge_title`, `event_challenge_body`.

## 📎 Kapcsolódások
- `docs/core_logic/ticket_settlement.md`
- `docs/core_logic/xp_and_tasks.md`
