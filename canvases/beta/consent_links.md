# ÁSZF és adatkezelés megnyitása regisztrációkor

## 🎯 Funkció
A regisztráció 3. lépésében az elfogadandó szövegek elolvashatók, mielőtt a felhasználó bejelöli őket.

Nem cél: a szövegek megírása, új elfogadás kérése a meglévő felhasználóktól.

## 🧠 Fejlesztési részletek
### Megoldás
- A két jelölőnégyzet sorában „Megnyitás” gomb van, amely a böngészőt nyitja meg.
- A cím a `TERMS_URL` és a `PRIVACY_URL` fordítási beállításból jön, mint a beállítások képernyőn. Cím nélkül a gomb nem látszik.

### Kockázat / rollback
Csak megjelenítés, az elfogadás szabálya nem változik. Visszavonás: a PR visszafordítása.

### DoD
- [ ] #1 Mindkét szöveg megnyitható a 3. lépésből.
- [ ] #2 A megnyitás nem jelöli be az elfogadást.
- [ ] #3 Cím nélkül nincs működésképtelen gomb.

## 🧪 Tesztállapot
Widget-tesztek 320 képpont széles képernyőn is.

## 🌍 Lokalizáció
Új kulcs magyarul és angolul: `auth_consent_open`.

## 📎 Kapcsolódások
- `docs/core_logic/registration_flow.md`
