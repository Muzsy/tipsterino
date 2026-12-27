# Ikon és indulókép az iPhone kezdőképernyőjén

## 🎯 Funkció
Az iPhone kezdőképernyőjére tett oldal ikonja egy magától rajzolt „T” lett a kacsintó labda helyett, és megnyitáskor 2-3 másodpercig fekete a képernyő.

## 🧠 Fejlesztési részletek
- Az ikon `data:` címként az `index.html` fájlba kerül, így nincs mit letölteni. Az iOS 27 ismert hibája, hogy a letöltendő ikon helyett betűt rajzol; a próbaoldalon a jelszó is akadály lehet.
- Az indulóképet a `startup-image.js` rajzolja a telefon képernyőméretére, világos és sötét változatban. Az iPhone az ikon kitételekor menti el.

### Kockázat / rollback
A PR visszafordítása.

### DoD
- [ ] #1 Az ikonhoz nem kell letöltés.
- [ ] #2 iPhone-on a böngészőben mindkét indulókép elkészül a képernyő méretében, máshol és a megnyitott appban egyik sem.

## 🧪 Tesztállapot
Próba Chromiumban, az éles Content-Security-Policy mellett. iPhone-on kézzel.

## 🌍 Lokalizáció
Nincs új kulcs, a képen csak a név áll.

## 📎 Kapcsolódások
- `docs/setup/web_release.md`
