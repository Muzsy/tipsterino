# Választható kinézetek

## 🎯 Funkció
A felhasználó a beállításokban két kinézet közül választ: Matricás vagy Lelátó. Mindkettő világos és sötét módban is működik, és később új kinézet is hozzáadható. Az oldalak elrendezése is megújul.

## 🧠 Fejlesztési részletek
* Az elrendezés közös, a színek, betűk, sarkok és rajzok kinézetenként cserélhetők. Szabályok: `docs/architect/style_guide.md`.
* Alapértelmezett: Matricás. A választás az eszközön marad.
* Csapatok: mez vagy sál a klub színeiben, címer nélkül. Ismeretlen klub szürke rajzot kap.
* Avatarok: hat rajz és a névből vett betűk. A régi kulcsok rajzot kapnak, adatbázis-módosítás nincs.
* Regisztráció: egy cím, a gomb közvetlenül a mezők alatt, teljes szélességű összegző, magyar avatarnevek.
* Széles ablakban a szelvény a meccsek mellett nyitva van.
* Nem cél: ranglista, feladatok, kihívások képernyői (csak a mintájuk készül el), logó, közösségi menüpont.

## 🧪 Tesztállapot (DoD)
- [ ] #1 A kinézet választható, azonnal látszik és megmarad.
- [ ] #2 Mindkét kinézetnek van világos és sötét módja, a szöveg kontrasztja legalább 4,5:1.
- [ ] #3 Új kinézet egy leíróval és egy rajzmappával hozzáadható, a hiányzó rajzot teszt jelzi.
- [ ] #4 A regisztráció jelzett hibái megszűntek.
- [ ] #5 Telefonon és széles ablakban is használható minden fő oldal.
- [ ] #6 Van minta a ranglistára és a kihívásokra.
- [ ] #7 Minden betű és rajz az app része, nincs külső szerver.

## 🌍 Lokalizáció
Új kulcsok magyarul és angolul: `settings_look`, `look_*`, `avatar_*`.
