# A kezdőképernyős útmutató a Beállításokban

## 🎯 Funkció
A főoldali kártya tolakodó volt. Az útmutató a Beállításokba kerül, és csak kérésre nyílik meg.

## 🧠 Fejlesztési részletek
`InstallTile` a megjelenési beállítások után, koppintásra ablakban mutatja a lépéseket. A kártya és a bezárását tároló beállítás megszűnik.

### Kockázat / rollback
Kevesebben találják meg. Visszavonás: a PR visszafordítása.

### DoD
- [ ] #1 A főoldalon nincs útmutató.
- [ ] #2 Mobilböngészőben a Beállításokból megnyitható, a telefonnak megfelelő lépésekkel.
- [ ] #3 Az appban, gépen és a kezdőképernyőről megnyitva nem látszik.

## 🧪 Tesztállapot
Widgettesztek.

## 🌍 Lokalizáció
A `home_install_*` kulcsok új neve `settings_install*`.

## 📎 Kapcsolódások
- `docs/setup/launch.md`
