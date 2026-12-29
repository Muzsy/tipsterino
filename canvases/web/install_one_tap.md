# Kitétel a kezdőképernyőre egy koppintással

## 🎯 Funkció
A Beállítások „Ikon a kezdőképernyőre” sora Androidon a böngésző saját telepítő ablakát nyitja meg. Ahol ilyen nincs, rövid, képes útmutatót mutat.

## 🧠 Fejlesztési részletek
Az `install-prompt.js` elteszi a `beforeinstallprompt` eseményt, az `InstallBrowser` ezt adja az appnak. Az `InstallGuide` a böngésző azonosítója alapján választ lépéseket.

### Kockázat / rollback
Az iOS menüi változhatnak; a Safari verzióját az `InstallGuide` kezeli. Visszavonás: a PR visszafordítása.

### DoD
- [ ] #1 Ahol a böngésző felkínálja, egy koppintás a saját telepítő ablakát nyitja meg.
- [ ] #2 Máshol rövid, képes útmutató jelenik meg a böngésző és az iOS verziója szerint.
- [ ] #3 Más appban megnyitva előbb a böngészőbe küld, és a link kimásolható.
- [ ] #4 Az értesítések iPhone-os sora ugyanide visz.
- [ ] #5 A főoldalon és a kezdőképernyőről megnyitva nem látszik.

## 🧪 Tesztállapot
Unit- és widgettesztek, próba telefon méretű böngészőben.

## 🌍 Lokalizáció
Új `settings_install_*` kulcsok, a `settings_install_body_*` kulcsok megszűnnek.

## 📎 Kapcsolódások
- `docs/setup/web_release.md`
- `canvases/web/install_in_settings.md`
