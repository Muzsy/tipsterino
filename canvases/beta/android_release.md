# Android-kiadás és hibajelentés előkészítése

## 🎯 Funkció
Az app aláírt kiadási csomagként lefordítható, a hibákról pedig jelentés küldhető, amint a fiókok és a kulcsok megvannak.

Nem cél: végleges appazonosító, fiókok létrehozása, távoli Supabase-projekt, áruházi feltöltés.

## 🧠 Fejlesztési részletek
### Megoldás
- A kiadási build a `key.properties` fájlból ír alá; nélküle debug kulccsal készül, amelyet az áruház elutasít.
- A kézzel indítható `Android release` folyamat hiányzó titoknál vagy helyőrző appazonosítónál leáll.
- A Sentry csak `SENTRY_DSN` megadásakor indul, felhasználói adat nélkül.
- A `CI` minden PR-nél lefordítja a kiadási csomagot, és ellenőrzi az internet-engedélyt.

### Kockázat / rollback
A `sentry_flutter` miatt a `web_socket_channel` 3-as verzióra vált, ezt a Realtime használja; az élő csevegésteszt fedi. Visszavonás: a PR visszafordítása.

### DoD
- [ ] #1 A kiadási build eléri az internetet.
- [ ] #2 Titok nem kerül a repóba, és hiányzó titoknál nem készül csomag.
- [ ] #3 A hibajelentés cím nélkül kikapcsolva marad, a felhasználó adatait nem csatolja.
- [ ] #4 A tulajdonos teendői lépésenként le vannak írva.

## 🧪 Tesztállapot
Unit-tesztek és kiadási build a `CI`-ban. A kiadási folyamat titkok nélkül nem próbálható ki végig.

## 🌍 Lokalizáció
Nincs új szöveg.

## 📎 Kapcsolódások
- `docs/setup/beta_release.md`
- `docs/setup/secret_management.md`
