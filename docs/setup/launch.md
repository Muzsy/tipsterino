# Indulás: először web

A Tipsterino böngészőben indul, a `https://tipsterino.hu` címen. Az androidos app közben készülhet, de nem tartja fel az indulást. iOS-app később lesz, addig iPhone-on is a böngészős verzió szolgál.

A lépések ebben a sorrendben következnek. Az éles példány telepítéséhez és minden éles kiadáshoz a projekt tulajdonosának külön engedélye kell.

## 1. Javítandó az indulás előtt
Kész: a jelszó-visszaállító link bármelyik böngészőben, a kezdőképernyő ikonja és útmutatója (a Beállításokban, mobilböngészőben), a megosztott link előnézete (`docs/setup/web_release.md`).

Az adatkezelési tájékoztatóból kikerült a Google Playről szóló mondat, az androidos kiadáskor kell visszatenni (`docs/setup/android_release.md`).

## 2. Próba valódi telefonon, a próbaoldalon
iPhone-on Safariban és Chrome-ban, Androidon Chrome-ban, és kezdőképernyőre téve is:
1. Meghívólink megnyitása egy csevegőappból, regisztráció, megerősítő levél, belépés.
2. Jelszó-visszaállítás, úgy is, hogy a levél linkje másik böngészőben nyílik meg.
3. Szelvény leadása és elszámolása valódi meccsel, napi bónusz.
4. Üzenet, barátkérés és kihívás két telefon között, a kihívás lezárásáig.
5. Fióktörlés.

## 3. Éles adatok és jogi oldalak
- API-Football Pro csomag, a bajnokságok megerősítése (`docs/setup/fixtures_sync.md`).
- A `site/operator.json` kitöltése, benne az `EFFECTIVE_DATE` az indulás napja (`docs/setup/website.md`).
- DNS: `docs/setup/vps_supabase.md`, „eles” oszlop. A `.com` cím nem kell az induláshoz.
- Ajánlott: Sentry-fiók, hogy a felhasználóknál történő hibák kiderüljenek (`docs/setup/web_release.md`).

## 4. Éles példány
1. Telepítés és kiadás: `docs/setup/vps_supabase.md`, `docs/setup/web_release.md`.
2. Napi mentés, másolat a szerveren kívül, egy visszaállítási próba.
3. Ellenőrzés a `docs/setup/web_release.md` listája szerint.

## 5. Meghívottak
Kis körrel, meghívólinkkel. Az első admint a szerveren kell felvenni (`docs/core_logic/admin.md`). Naponta át kell nézni a jelentéseket a kezelőfelületen és a hibákat.

## Ami nem tartja fel az indulást
- **Android:** Google Play-fiók, aláíró kulcs, tesztelők, áruházi adatlap (`docs/setup/android_release.md`). A kód közös, ezért minden változtatásnál a CI az androidos csomagot is elkészíti.
- **Értesítés bezárt oldalnál:** az appon belüli jelzés működik. A push külön döntés; iPhone-on csak a kezdőképernyőre tett oldalról megy, iOS 16.4-től ([WebKit](https://webkit.org/blog/13878/web-push-for-web-apps-on-ios-and-ipados/)).
- **Első betöltés:** kb. 4,3 MB, ismételt megnyitáskor szinte semmi. Mérve 2026-12-27-én Chromiumban, 10 Mbit/s és négyszeres processzorlassítás mellett: 4,1, majd 1,1 másodperc. iPhone-on nagyobb a letöltés, ott még nem mértük. Előre elkészített brotli tömörítéssel kb. 20 százalékkal kisebb lehetne.
- **Kereső:** a Google az app képernyőit várhatóan gyengén látja, a meghívólinkes indulásnak ez nem baj.
- **iOS-app:** Apple fejlesztői fiók kell hozzá, később.

## Utána: más országok a tipsterino.com címen
Az oldal többnyelvű és több régiós lesz: ugyanez az oldal a `tipsterino.com` címen is elindul, legalább angolul. A magyar indulást ez nem tartja fel. A fejlesztési szabályok az `AGENTS.md` „Több nyelv és régió” részében vannak.

A `tipsterino.com` még nincs megvéve. Ha megvan, a külföldi indulásig ideiglenes (302-es) átirányítással a `tipsterino.hu`-ra visz, mert a véglegeset a böngészők megjegyzik. Ami már most is több országra jó: az app magyar és angol, és a kezdési időket az eszköz időzónájában mutatja.

Eldöntendő és megoldandó előtte:
- **Közös vagy külön adatbázis:** ugyanazok a játékosok, barátok és ranglisták legyenek-e a két címen. A többi pont ettől függ.
- **Időzóna:** a napi és heti határok (feladatok, ranglista, csapatmeccs) most a szerveren `Europe/Budapest` szerint vannak.
- **Levelek:** a szövegük magyar. A `recovery.html` csak a `SITE_URL` címéről kért linket teszi bármelyik böngészőben használhatóvá, a második címet ott is fel kell venni.
- **Linkek:** a meghívólink és a jogi oldalak címe a build `SITE_URL` értékéből jön, az előnézet szövege és képének címe viszont az `app/web/index.html` fájlban rögzített.
- **Jogi oldalak:** az ÁSZF angolul is megvan (`/en/terms/`), a többi oldal csak magyarul. Mind magyar jogra van írva. A hiányzó angol szövegek és a célországok szabályai (korhatár, tippjátékok megítélése) külön átnézést kérnek.
