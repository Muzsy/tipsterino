# Jelzések az appon belül

## 🎯 Funkció
Üzenet, barátkérés és kihívás akkor is feltűnik, ha a felhasználó éppen más oldalon van.

Nem cél: Értesítés bezárt app vagy böngésző mellett (push); az Események lista tartalmának bővítése.

## 🧠 Fejlesztési részletek
* Az ok: az olvasatlan üzenetek számát csak a Barátok oldal mutatta, a harang az üzeneteket nem számolta, és csak betöltéskor frissült.
* Számláló a Profil menüponton, a Barátok és a Kihívások során; felugró jelzés minden képernyő tetején.
* A `user_events` bekerül a Realtime-publikációba, hogy a kihívás is azonnal jelezzen.
* A szabályok: `docs/core_logic/notifications.md`.

## 🧪 Tesztállapot (DoD)
- [ ] #1 Számláló a menüben, a Profil oldalon és a harangon, frissítés nélkül
- [ ] #2 Felugró jelzés új üzenetről, barátkérésről és kihívásról
- [ ] #3 Megnyitás után eltűnik
- [ ] #4 A `user_events` a Realtime-publikációban

## 🌍 Lokalizáció
Új kulcsok magyarul és angolul: `notice_*`.
