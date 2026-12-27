# Négy új választható kinézet

## 🎯 Funkció
A Matricás és a Lelátó mellett a felhasználó a Gombfoci, a Képregény, a Játékterem és a Letisztult kinézetet is választhatja, világos és sötét módban. Ákos döntése, 2026-12-27.

Nem cél: Az elrendezés változtatása, az alapértelmezett kinézet cseréje.

## 🧠 Fejlesztési részletek
* Négy új `LookStyle` a `looks/` mappában, saját palettával, betűkkel, csapatrajzzal, képekkel és avatarokkal.
* `LookStyle.outlineWidth`: vonal a fő gombok és a `HeroBox` körül. `LookStyle.displayScale`: a címbetű méretének kiegyenlítése.
* Az új betűk csak latin betűket tartalmaznak, összesen 1 MB, mert a böngésző induláskor mindet letölti.

## 🧪 Tesztállapot (DoD)
- [ ] #1 Mind a négy kinézet választható, és minden rajza megvan
- [ ] #2 Minden szöveg kontrasztja legalább 4,5:1 világos és sötét módban
- [ ] #3 A kinézetek és az avatarok neve magyarul és angolul is megvan

## 🌍 Lokalizáció
Új kulcsok: `look_*` és `avatar_<kinézet>_*`, magyarul és angolul.
