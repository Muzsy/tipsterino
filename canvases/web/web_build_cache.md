# Webes build elavult gyorsítótár nélkül

## 🎯 Funkció
Új csomag felvétele után a webes kiadásból se maradjon ki a csomag webes része.

## 🧠 Fejlesztési részletek
A Flutter az `app/.dart_tool/flutter_build` alatt tárolja a webes csomagok listáját, és új csomagnál nem frissíti. A 2026-12-26-i próbakiadásból így maradt ki a `share_plus`: a „Megosztás” gomb hiba nélkül csak a linket másolta. A `build_web.sh` ezért build előtt törli ezt a mappát.

### Kockázat / rollback
A build néhány másodperccel lassabb. Visszavonás: a törlő sor eltávolítása.

### DoD
- [ ] #1 A webes build friss csomaglistával készül akkor is, ha a gépen maradt korábbi build.
- [ ] #2 Az élesítő és a CI build parancsa nem változik.

## 🧪 Tesztállapot
Build elavult listával, majd a lista ellenőrzése.

## 🌍 Lokalizáció
Nem érinti.

## 📎 Kapcsolódások
- `docs/setup/web_release.md`
