# Saját jelszókérő oldal a próbaoldalon

## 🎯 Funkció
A Messengerből megnyitott próbaoldal nem kérte a közös jelszót, csak a 401-es válasz oldalát mutatta, ahol az újratöltés sem segített. A jelszót ott is meg lehessen adni.

## 🧠 Fejlesztési részletek
- A Messenger beépített böngészője nem mutatja a böngészők jelszókérő ablakát. A 401-es válasz ezért a `site-password.html` űrlapja, és a `WWW-Authenticate` fejléc elmarad, így máshol sem ugrik fel ablak fölötte.
- Az űrlap a jelszót `Authorization` fejlécben küldi el, a szerver a `site-access.sh` sütijével válaszol. Címbe nem kerülhet, mert a mezőnek nincs neve.
- A fájl a Caddyfile mellett van, nem a weboldal kiadásában: a weboldal visszaállítása után is megmarad.

### Kockázat / rollback
A PR visszafordítása.

### DoD
- [ ] #1 Jelszó nélkül minden cím 401-et ad, a tartalom nem látszik.
- [ ] #2 Jó jelszó után ugyanaz a cím nyílik meg, a jelszó nem kerül címbe.
- [ ] #3 Rossz jelszónál, hálózat nélkül és süti nélkül érthető üzenet jelenik meg.

## 🧪 Tesztállapot
Próba Caddy 2.10.2-vel és Chromiumban. Messengerben nem próbált.

## 🌍 Lokalizáció
Magyarul és angolul az oldalban, a böngésző nyelve szerint. Csak a próbaoldalon látszik.

## 📎 Kapcsolódások
- `docs/setup/vps_supabase.md`
