# E-mail-cím megerősítése bármelyik eszközön

## 🎯 Funkció
A telefonon indított regisztráció megerősítő linkje asztali gépen „code challenge does not match previously saved code verifier” hibát írt ki, pedig a cím megerősítése sikerült. A link bármelyik böngészőben működjön, és minden kimenetelnél érthető szöveg és teendő jelenjen meg.

## 🧠 Fejlesztési részletek
- **Ok:** a link `code` értéke csak a regisztráló böngészőben tárolt párjával váltható be. Ha a másik böngészőben egy korábbi regisztráció párja maradt meg, a szerver hibát ad.
- **Levél:** a weboldalról indított regisztráció `token_hash` értéket küld, mint a jelszó-visszaállítás. Az appból indítotté változatlan.
- **Régi linkek:** `code` esetén a szerver már megerősítette a címet, ezért bármilyen hiba után belépést kérünk.
- **Lejárt vagy felhasznált link:** a szerver nem különbözteti meg őket. Belépés vagy új levél kérhető; ha a cím nem ismert, az oldal bekéri.
- A szerver hibaszövege egyik esetben sem jelenik meg.

### Kockázat / rollback
A levél sablonját és az oldalt együtt kell kiadni (`vps_release.sh` így tesz). Visszavonás: a PR visszafordítása.

### DoD
- [ ] #1 A weboldalról indított regisztráció linkje másik böngészőben is megerősít és beléptet.
- [ ] #2 A korábban kiküldött, `code` értékű link másik böngészőben belépést kér, hiba nélkül.
- [ ] #3 Lejárt vagy felhasznált linknél belépés és új levél kérhető, a cím ismerete nélkül is.
- [ ] #4 A szerver angol szövege sem itt, sem az újraküldésnél nem látszik.

## 🧪 Tesztállapot
Unit- és widgettesztek, integrációs teszt valódi Supabase-zel és levéllel a CI-ban, böngészős próba helyettesített szerverrel mind a hat kinézetben.

## 🌍 Lokalizáció
Új kulcsok: `auth_verify_request_title`, `auth_verify_request_body`. Átírt szövegek: `auth_callback_*`, `auth_verify_pending_resend_sent`.

## 📎 Kapcsolódások
- `docs/setup/web_release.md`
- `docs/core_logic/authentication_flow.md`
