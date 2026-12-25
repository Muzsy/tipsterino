# Fióktörlés

## 🎯 Funkció
A felhasználó az alkalmazásból, jelszóval megerősítve véglegesen törölheti a fiókját.

Nem cél: webes törlési kérelem oldala, távoli projekt módosítása.

## 🧠 Fejlesztési részletek
### Megoldás
- A `delete_own_account` függvény a szerveren ellenőrzi a jelszót, korlátozza a próbálkozásokat, és törli az `auth.users` sort; a többi adatot az idegen kulcsok kaszkádja viszi.
- A `DeleteAccountScreen` a beállításokból nyílik, leírja a következményeket, jelszót és megerősítést kér, siker után kijelentkeztet.

### Kockázat / rollback
A törlés nem vonható vissza, ezért jelszó és külön megerősítés kell hozzá. Visszavonás: a függvény eldobása új migrációval.

### DoD
- [ ] #1 Rossz jelszónál a törlés nem indul el, és a próbálkozás korlátozott.
- [ ] #2 Törlés után egyetlen tábla sem hivatkozik a felhasználóra.
- [ ] #3 A fiókkal nem lehet belépni, a felhasználónév újra szabad.
- [ ] #4 A képernyő leírja a következményeket, és megerősítést kér.

## 🧪 Tesztállapot
SQL-ellenőrzés, widget-tesztek, élő teszt a `CI - DB`-ben.

## 🌍 Lokalizáció
Új kulcsok magyarul és angolul: `delete_account_*`, `common_cancel`.

## 📎 Kapcsolódások
- `docs/core_logic/account_deletion.md`
- `docs/qa/db_checks.md`
