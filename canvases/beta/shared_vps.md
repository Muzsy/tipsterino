# Két példány egy közös szerveren

## 🎯 Funkció
A Tipsterino olyan szerverre kerül, amelyen más projekt is fut. Két külön példány lesz: `teszt` a fejlesztéshez és `eles` a bétához.

Nem cél: a telepítés maga, a másik projekt módosítása, az alkalmazás módosítása.

## 🧠 Fejlesztési részletek
### Megoldás
- A HTTPS a szerver közös Caddyjében végződik, onnan egy belső hálózaton jut a kérés a példány saját Caddyjéhez.
- A hivatalos Supabase-csomag rögzített nevei kikerülnek, hogy két példány elférjen egymás mellett. A Storage, az imgproxy és a Supavisor nem fut, mert az app nem használja.
- A korlátot példányonként egy systemd slice adja, így a másik projekt erőforrása nem fogyhat el.
- A migrációkat a szerveren a `psql` futtatja, fájlonként egy tranzakcióban. A `supabase db push` saját TLS nélküli adatbázishoz nem kapcsolódik.

### Kockázat / rollback
A két projekt egy gépen osztozik, a szerver hibája mindkettőt érinti. Visszavonás: a példány leállítása (`sh run.sh stop`), az adatai megmaradnak.

### DoD
- [ ] #1 Két példány fut egymás mellett ütközés nélkül, külön adatbázissal és kulcsokkal.
- [ ] #2 Kívülről csak a weboldal és az app által használt API érhető el, a belépési korlát látogatónként számol.
- [ ] #3 Egy paranccsal kiadható a `main` egy változata; a hibás migráció nem hagy nyomot, az előző weboldal visszaállítható.
- [ ] #4 A mentés titkosított, és egy üres példány teljesen visszaállítható belőle.
- [ ] #5 Mindkét példánynak együttes memória- és processzorkorlátja van.

## 🧪 Tesztállapot
Teljes próba fejlesztői gépen: telepítés, kiadás, adatbázis-ellenőrzések, integrációs tesztek, mentés, visszaállítás.

## 🌍 Lokalizáció
Nem érintett.

## 📎 Kapcsolódások
- `docs/setup/vps_supabase.md`
- `docs/setup/web_release.md`
