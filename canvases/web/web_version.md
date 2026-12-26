# Böngészős verzió

## 🎯 Funkció
Az alkalmazás böngészőben is használható a `https://tipsterino.hu` címen, ugyanabból a Flutter-kódból. A jogi oldalak mellette maradnak.

Nem cél: a VPS telepítése, külön asztali elrendezés (például állandó szelvényoszlop), logó, keresőoptimalizálás.

## 🧠 Fejlesztési részletek
### Megoldás
- Rendes címek (`/matches`), hogy a levelek linkjei, az újratöltés és a vissza gomb működjön.
- A levelek a böngészőben indított kérésnél a weboldalra mutatnak vissza, az appban indítottnál az appba.
- Ha a megerősítő linket máshol nyitják meg, a cím akkor is meg van erősítve: a képernyő belépést kér, nem hibát mutat.
- Széles ablakban oldalsó menü és középre zárt tartalom.
- A böngésző csak a saját szerverünkkel beszél: helyi motor és betűtípus, a ritka betűk a Caddyn át jönnek, szigorú CSP.
- A Caddy a hivatalos Supabase-beállítás mellett szolgálja ki az oldalt.

### Kockázat / rollback
Az app a telefonon is érintett: a betűtípus kb. 0,5 MB-tal növeli a csomagot, fekvő táblán oldalsó menü jelenik meg. Visszavonás: a PR visszafordítása.

### DoD
- [ ] #1 Minden képernyő közvetlen címmel megnyílik, ismeretlen cím nem ad hibaoldalt.
- [ ] #2 A megerősítő és a jelszó-visszaállító levél a weboldalra visz vissza.
- [ ] #3 Széles és keskeny ablakban is használható.
- [ ] #4 A böngésző nem kapcsolódik a Google-hoz vagy más idegen szerverhez.
- [ ] #5 Az app és a jogi oldalak egy Caddyvel kiszolgálhatók.

## 🧪 Tesztállapot
Unit- és widgettesztek, webes kiadási build a CI-ban, böngészős próba helyettesített szerverrel.

## 🌍 Lokalizáció
Új kulcs: `auth_callback_sign_in_needed`, `home_imprint`. A „telefon” szövegek helyett „eszköz”.

## 📎 Kapcsolódások
- `docs/setup/web_release.md`
- `docs/setup/vps_supabase.md`
