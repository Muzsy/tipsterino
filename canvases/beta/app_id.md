# Végleges Android-appazonosító

## 🎯 Funkció
Az androidos app azonosítója `hu.tipsterino.app` a `com.yourorg.tipsterino` helyőrző helyett.

Nem cél: az iOS és az asztali platformok azonosítója, a levelek linkjeinek címe (`io.tipsterino`).

## 🧠 Fejlesztési részletek
### Megoldás
- Az `applicationId`, a `namespace` és a `MainActivity` csomagja együtt változik.
- A kiadási folyamat helyőrzőt kereső ellenőrzése megszűnt, mert már nincs mit megfognia.

### Kockázat / rollback
A telefonra korábban telepített fejlesztői változat külön app marad, kézzel kell törölni. Visszavonás: a PR visszafordítása, az első áruházi feltöltésig.

### DoD
- [ ] #1 A kiadási csomag azonosítója `hu.tipsterino.app`.
- [ ] #2 A leírások az új azonosítót adják meg.

## 🧪 Tesztállapot
Kiadási build a `CI`-ban.

## 🌍 Lokalizáció
Nincs új szöveg.

## 📎 Kapcsolódások
- `docs/setup/beta_release.md`
