# Sáv a nyitva maradt lapon, ha új kiadás van

## 🎯 Funkció
Aki nyitva hagyja a lapot, a kiadás után is a régi változatot látja. Egy kis sáv ezt jelzi, és egy koppintással újratölt.

## 🧠 Fejlesztési részletek
A `build_web.sh` az appot utoljára módosító commitot `RELEASE_ID` néven az appba és a `version.json` fájlba írja. Az `appUpdateProvider` tízpercenként és a lapra visszatéréskor összeveti a kettőt. Az `AppUpdateBar` az `AppShell` része, saját helyet kap, így nem takar.

### Kockázat / rollback
Minden nyitott lap tízpercenként egy apró fájlt kér. Azonosító nélkül (fejlesztés, mobilapp) nincs ellenőrzés. Visszavonás: a PR visszafordítása.

### DoD
- [ ] #1 Régi, nyitva maradt lapon megjelenik a sáv, ha a szerveren más kiadás van; azonos kiadásnál nem.
- [ ] #2 Koppintásra újratölt, magától soha; bezárva csak későbbi kiadásnál jön vissza.
- [ ] #3 Nem zavar: csak az öt fő oldalon látszik, és a főoldalon, a meccseknél megkezdett szelvény mellett sem.
- [ ] #4 320 képpont szélesen is elfér mind a hat kinézetben.
- [ ] #5 A build ugyanazt az azonosítót írja az appba és a `version.json` fájlba.

## 🧪 Tesztállapot
Widgettesztek, és a kiadási build kipróbálása böngészőben.

## 🌍 Lokalizáció
Új kulcsok: `update_available`, `update_reload` (HU, EN).

## 📎 Kapcsolódások
- `docs/setup/web_release.md`
