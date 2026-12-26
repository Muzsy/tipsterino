# Saját üzemeltetésű Supabase előkészítése

## 🎯 Funkció
Az éles Supabase egy VPS-en fut, nem felhős projektként. A kiadási leírás, a kiadási folyamat és a kód ehhez igazodik.

Nem cél: a VPS kiválasztása és telepítése, a weboldal kiszolgálása.

## 🧠 Fejlesztési részletek
### Megoldás
- Új leírás a hivatalos `self-hosted/v0.8.7` csomaghoz, és egy kiegészítő Compose-fájl a mi beállításainkkal.
- A `sync-fixtures` a `supabase-js` csomagot teljes névvel hivatkozza, mert a saját szerver nem olvassa a függvény `deno.json` fájlját.
- Az új táblák és sorszámozók alapból zártak minden környezetben, ahogy az új saját szervereken.
- A kiadási folyamatnak egyetlen, éles környezete van.

### Kockázat / rollback
A migráció után minden új táblához kimondott jogosultság kell, a meglévők nem változnak. Visszavonás: a PR visszafordítása, az alapjogok visszaadása új migrációval.

### DoD
- [ ] #1 A letöltő függvény a saját szerver import mapjával is betölthető.
- [ ] #2 A meglévő jogosultságok nem változnak, az új objektumok zártak.
- [ ] #3 Az adatbázis csak a szerverről érhető el.
- [ ] #4 A mentés hibánál nem töröl régi mentést.

## 🧪 Tesztállapot
SQL-ellenőrzések, Deno-tesztek, a `CI - DB` valódi Supabase-zel.

## 🌍 Lokalizáció
Nincs új szöveg.

## 📎 Kapcsolódások
- `docs/setup/vps_supabase.md`
- `docs/setup/beta_release.md`
