# Meghívólink képernyői

## 🎯 Funkció
A felhasználó megoszthatja a saját meghívólinkjét, és aki megnyitja, regisztrálhat vele vagy barátkérést kap.

Nem cél: csapatmeghívó, jutalom a meghívásért, a telefonos app megnyitása a linkről.

## 🧠 Fejlesztési részletek
* Barátok meghívása (`/invite-friends`): megosztás, másolás, új link kérése megerősítés után. A Barátok képernyőről nyílik.
* A link oldala (`/meghivo/<kód>`): vendég is látja, ki hívta meg. Regisztrációnál a kód a szerverre kerül, belépés után a link oldala jön vissza.
* A megosztáshoz új csomag kell: `share_plus`. Ha a böngésző nem tud megosztani, a link a vágólapra kerül.
* A szabályok: `docs/core_logic/invites.md`.

## 🧪 Tesztállapot (DoD)
- [ ] #1 Saját link megosztása, másolása, cseréje
- [ ] #2 A link oldala vendégnek és tagnak
- [ ] #3 A kód a regisztrációval elmegy
- [ ] #4 Érvénytelen kód és hiba

## 🌍 Lokalizáció
Új kulcsok magyarul és angolul: `invites_*`.
