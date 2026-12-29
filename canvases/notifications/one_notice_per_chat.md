# Egy olvasatlan beszélgetés, egy értesítés

## 🎯 Funkció
Egy pörgős baráti vagy csapatbeszélgetés ne töltse meg az értesítéseket: amíg olvasatlan, egy jelzés maradjon róla.

## 🧠 Fejlesztési részletek
A harang már beszélgetésenként egy sort mutat és egyet számol. A felugró sáv csak az első olvasatlan üzenetnél jelenik meg. Bezárt oldalnál a következő értesítés olvasás után vagy egy nap múlva megy (eddig egy óra), és a `push-worker.js` előbb bezárja a régit, mert a `tag` ezt iPhone-on nem mindig oldja meg. Leírás: `docs/core_logic/push.md`, `docs/core_logic/notifications.md`.

### Kockázat / rollback
Új adat nincs. A két trigger függvénye azonos néven cserélődik, a visszaállítás az előző változat.

### DoD
- [ ] #1 A sáv egy olvasatlan beszélgetésnél és a csapatchatnél egyszer ugrik fel.
- [ ] #2 Bezárt oldalnál olvasatlan beszélgetésről naponta legfeljebb egy értesítés megy.
- [ ] #3 Az új értesítés a régi helyére kerül.

## 🧪 Tesztállapot
SQL-ellenőrzés, widgettesztek, a worker Chromiumban.

## 🌍 Lokalizáció
Nincs új kulcs.

## 📎 Kapcsolódások
- `docs/core_logic/push.md`
