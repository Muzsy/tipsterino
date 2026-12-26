# Üzenetek az értesítések között

## 🎯 Funkció
A beszélgetés bárhonnan legfeljebb két koppintás, a jelzések pedig könnyen eltűnnek.

Nem cél: push értesítés; esemény a barátkérés elfogadásáról; új adatbázistábla.

## 🧠 Fejlesztési részletek
* Az ok: a beszélgetéshez a Profil, Barátok, másik profil, Csevegés úton kellett végigmenni, és a harang az üzenetet nem mutatta.
* A sorok az élő adatokból állnak össze az appban, migráció nem kell.
* A szabályok: `docs/core_logic/notifications.md`.

## 🧪 Tesztállapot (DoD)
- [ ] #1 Üzenet, barátkérés és kihívás az Események között, egy koppintással megnyitva; beszélgetésenként egy sor
- [ ] #2 Harang minden fő oldalon; a Barátok sora a beszélgetést nyitja meg
- [ ] #3 Megnyitás és „mindet olvasottként” után minden számláló azonnal frissül, a be nem töltött eseményeké is
- [ ] #4 A harang és a Profil fül nem mutatja kétszer ugyanazt a számot

## 🌍 Lokalizáció
Új kulcsok magyarul és angolul: `friends_open_profile`, `friends_answer_request`.
