# Webes indulás előtti javítások

## 🎯 Funkció
A böngészős verzió telefonon is megbízhatóan használható legyen az induláskor.

Nem cél: végleges logó, push értesítés, a jogi szövegek módosítása.

## 🧠 Fejlesztési részletek
- **Jelszó-visszaállítás:** a link eddig a kérő böngészőben tárolt kódot is igényelte. iPhone-on a levél az alapértelmezett böngészőt nyitja meg, a kezdőképernyőre tett oldal tárhelye pedig külön van. A levél ezért a weboldalról indított kérésnél `token_hash` értéket küld, amelyet az app `verifyOTP` hívással vált be. Az appból indított kérés levele változatlan, mert levélből az app címe nem nyitható meg.
- **Router:** a `goRouterProvider` figyelte a munkamenet jelzőjét, ezért minden eseménynél új router készült, amely a főoldalról indul. Most csak a router frissíti magát.
- **Kezdőképernyő:** `InstallHint` kártya a főoldalon. A bezárását az eszköz megjegyzi.
- **Megosztott link:** `og:` adatok az `app/web/index.html` fájlban.

### Kockázat / rollback
A levél sablonját és az oldalt együtt kell kiadni (`vps_release.sh` így tesz). A router javítása az androidos appot is érinti: kijelentkezés után védett oldalról a belépés nyílik meg. Visszavonás: a PR visszafordítása.

### DoD
- [ ] #1 A weboldalon kért jelszó-visszaállító link másik böngészőben is megnyitja az új jelszó űrlapját.
- [ ] #2 Az androidos appban kért link a korábbi módon működik.
- [ ] #3 A munkamenet eseményei (belépés, megújított token) nem viszik el a felhasználót a megnyitott oldalról.
- [ ] #4 iPhone-on és Androidon, böngészőben, belépés után bezárható útmutató látszik; ikonról megnyitva nem.
- [ ] #5 A kezdőképernyő ikonja kitöltött, a megosztott linknek címe, szövege és képe van.

## 🧪 Tesztállapot
Unit- és widgettesztek, integrációs teszt valódi Supabase-zel és levéllel a CI-ban, böngészős próba helyettesített szerverrel.

## 🌍 Lokalizáció
Új kulcsok: `auth_forgot_password_sent_app`, `home_install_title`, `home_install_body_ios`, `home_install_body_android`.

## 📎 Kapcsolódások
- `docs/setup/launch.md`
- `docs/setup/web_release.md`
