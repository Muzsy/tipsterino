# Barátok és chat jogosultságai

## 🎯 Funkció
A barátkérések és az üzenetek szabályait az adatbázis tartsa be, ne csak az app.

Nem cél: felhasználó tiltása, üzenet jelentése, törlés a felületről.

## 🧠 Fejlesztési részletek
### Szabályok
| Művelet | Ki teheti meg |
| --- | --- |
| Barátkérés létrehozása | a kérő, csak `pending` állapottal |
| Elfogadás, elutasítás | csak a címzett, amíg a kérés `pending` |
| Résztvevők átírása | senki |
| Ugyanaz a pár másodszor, bármelyik irányban | senki |
| Kapcsolat törlése | bármelyik fél, de elutasított sort csak a címzett |
| Üzenetküldés | csak elfogadott barátnak |
| Üzenet módosítása | csak a címzett, csak a `read_at` mezőt |
| Üzenet törlése | senki |

### Ákos jóváhagyására vár
- Az elutasított kérő nem küldhet újra kérést, a másik fél igen.
- Üzenetet egyik fél sem törölhet.

### Megoldás
- Oszlopszintű GRANT és szigorúbb RLS policy-k.
- `friends_pair_ux` egyedi index a rendezett párra. A migráció a meglévő fordított párokból az erősebb sort tartja meg (`accepted`, majd `pending`, majd a régebbi).
- `friends` elsődleges kulcsot kap: enélkül a Realtime-publikációba vett táblán minden UPDATE és DELETE hibát adna.
- `friends` és `messages` bekerül a `supabase_realtime` publikációba.
- App: külön hibaüzenet, ha a címzett nem barát. Az elutasított kérő „Kérés elküldve” állapotot lát, újraküldés gomb nélkül.

### Kockázat / rollback
A migráció törli a duplikált fordított párokat; ez csak mentésből állítható vissza. A policy-k új migrációval visszaállíthatók.

### DoD
- [ ] #1 Barátkérés csak `pending` állapottal jöhet létre.
- [ ] #2 A kérést csak a címzett fogadhatja el, a résztvevők nem írhatók át.
- [ ] #3 Egy pár csak egyszer szerepelhet, iránytól függetlenül.
- [ ] #4 Üzeneten csak a címzett módosíthat, és csak a `read_at` mezőt.
- [ ] #5 Üzenet csak elfogadott barátnak küldhető.
- [ ] #6 Mindkét tábla élőben frissül.
- [ ] #7 SQL-teszt bizonyítja, hogy a tiltott műveletek elbuknak.

## 🧪 Tesztállapot
- `supabase/sql_checks/friends_chat_permissions_checks.sql`
- `app/test/integration/chat_integration_test.dart` (élő Supabase)
- unit és widget tesztek az új állapotokra

## 🌍 Lokalizáció
Új kulcs: `chat_error_not_friends` (EN + HU).

## 📎 Kapcsolódások
- `canvases/friends_feature_migration.md`
- `docs/qa/db_checks.md`
