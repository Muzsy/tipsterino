# A próbaoldal megjegyzi a belépést

## 🎯 Funkció
Az iPhone kezdőképernyőjéről megnyitott próbaoldal bezárás után elfelejtette a közös jelszót, és a 401-es válasz oldalát mutatta (korábban fehér képernyőt). A jelszót böngészőnként csak egyszer kelljen megadni.

## 🧠 Fejlesztési részletek
- A közös jelszó marad. Sikeres megadása után a Caddy tartós sütit ad, benne véletlen kulccsal, és aki ezt küldi, attól nem kér jelszót. Minden oldalmegnyitás újabb egy évre meghosszabbítja.
- A kulcs csak a szerveren van, a `site-access.caddy` fájlban. A `site-access.sh` a meglévő jelszó-lenyomatból írja újra a fájlt, a kiadás magától futtatja.
- Az éles oldalon nincs közös jelszó, a script ott nem csinál semmit.

### Kockázat / rollback
A `header` a Caddyben alapból a `basic_auth` előtt fut; a Caddyfile `order` sora nélkül a süti jelszó nélkül is kimehetne. Visszafordításkor a `site-access.caddy` fájlt is vissza kell írni.

### DoD
- [ ] #1 Jelszó és érvényes süti nélkül minden cím 401-et ad, sütit nem.
- [ ] #2 Jelszó után az újranyitott böngésző jelszó nélkül betölti az appot, a manifestet és a push-workert.
- [ ] #3 Az éles oldal nem kér jelszót, és nem ad sütit.

## 🧪 Tesztállapot
Próba Caddy 2.10.2-vel és Chromiumban. iPhone-on nem próbált.

## 🌍 Lokalizáció
Nincs új szöveg.

## 📎 Kapcsolódások
- `docs/setup/vps_supabase.md`
