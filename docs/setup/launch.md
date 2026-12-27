# Indulás: először web

A Tipsterino böngészőben indul, a `https://tipsterino.hu` címen. Az androidos app közben készülhet, de nem tartja fel az indulást. iOS-app később lesz, addig iPhone-on is a böngészős verzió szolgál.

A lépések ebben a sorrendben következnek. Az éles példány telepítéséhez és minden éles kiadáshoz a projekt tulajdonosának külön engedélye kell.

## 1. Javítandó az indulás előtt
| Hiány | Miért számít | Megoldás |
| --- | --- | --- |
| A jelszó-visszaállító link csak ott működik, ahol kérték | iPhone-on a levél linkje az alapértelmezett böngészőben nyílik meg. Aki máshonnan (másik böngésző, kezdőképernyőre tett oldal) kérte, annak a link „lejárt”. | A levél sablonja `token_hash` értéket küldjön, az app `verifyOTP` hívással váltsa be (`supabase/templates/recovery.html`, `password_reset_repository.dart`) |
| A kezdőképernyő ikonja | Az `apple-touch-icon` átlátszó sarkú és 192 képpontos | Kitöltött hátterű, 180 képpontos ikon |
| A megosztott link előnézete | A meghívólinkhez a csevegőappokban nincs kép és saját cím | `og:title`, `og:description`, `og:image` az `app/web/index.html` fájlban |
| Tanács a kezdőképernyőre tételhez | iPhone-on az oldal magától nem ajánlja fel, és a sokáig nem látogatott oldal tárolt adatait, így a belépést is, a Safari törölheti | Rövid, bezárható útmutató bejelentkezés után |
| Jogi szövegek | Az adatkezelési tájékoztató a Google Playről is ír, pedig az app ott még nincs fent | A mondat kerüljön ki az androidos kiadásig |

## 2. Próba valódi telefonon, a próbaoldalon
iPhone-on Safariban és Chrome-ban, Androidon Chrome-ban, és kezdőképernyőre téve is:
1. Meghívólink megnyitása egy csevegőappból, regisztráció, megerősítő levél, belépés.
2. Jelszó-visszaállítás.
3. Szelvény leadása és elszámolása valódi meccsel, napi bónusz.
4. Üzenet, barátkérés és kihívás két telefon között, a kihívás lezárásáig.
5. Fióktörlés.

## 3. Éles adatok és jogi oldalak
- API-Football Pro csomag, a bajnokságok megerősítése (`docs/setup/fixtures_sync.md`).
- A `site/operator.json` kitöltése, benne az `EFFECTIVE_DATE` az indulás napja (`docs/setup/website.md`).
- DNS: `docs/setup/vps_supabase.md`, „eles” oszlop.
- Ajánlott: Sentry-fiók, hogy a felhasználóknál történő hibák kiderüljenek (`docs/setup/web_release.md`).

## 4. Éles példány
1. Telepítés és kiadás: `docs/setup/vps_supabase.md`, `docs/setup/web_release.md`.
2. Napi mentés, másolat a szerveren kívül, egy visszaállítási próba.
3. Ellenőrzés a `docs/setup/web_release.md` listája szerint.

## 5. Meghívottak
Kis körrel, meghívólinkkel. Naponta át kell nézni a jelentéseket (`docs/data_model/blocks_and_reports_doc.md`) és a hibákat.

## Ami nem tartja fel az indulást
- **Android:** Google Play-fiók, aláíró kulcs, tesztelők, áruházi adatlap (`docs/setup/android_release.md`). A kód közös, ezért minden változtatásnál a CI az androidos csomagot is elkészíti.
- **Értesítés bezárt oldalnál:** az appon belüli jelzés működik. A push külön döntés; iPhone-on csak a kezdőképernyőre tett oldalról megy, iOS 16.4-től ([WebKit](https://webkit.org/blog/13878/web-push-for-web-apps-on-ios-and-ipados/)).
- **Első betöltés:** kb. 4,3 MB, ismételt megnyitáskor szinte semmi. Mérve 2026-12-27-én Chromiumban, 10 Mbit/s és négyszeres processzorlassítás mellett: 4,1, majd 1,1 másodperc. iPhone-on nagyobb a letöltés, ott még nem mértük. Előre elkészített brotli tömörítéssel kb. 20 százalékkal kisebb lehetne.
- **Kereső:** a Google az app képernyőit várhatóan gyengén látja, a meghívólinkes indulásnak ez nem baj.
- **iOS-app:** Apple fejlesztői fiók kell hozzá, később.
