# ÁSZF, adatkezelési és fióktörlési oldal

## 🎯 Funkció
Nyilvános weboldalak a tipsterino.hu alá: ÁSZF, adatkezelési tájékoztató és fióktörlés az app nélkül, a Google Play feltételei szerint.

Nem cél: közzététel, tárhely kiválasztása, az app módosítása.

## 🧠 Fejlesztési részletek
### Megoldás
- Statikus HTML a `site/` mappában, JavaScript, süti és külső betűtípus nélkül.
- A `scripts/build_site.py` a helyőrzőket a gitből kizárt `site/operator.json` alapján tölti ki.
- A szövegek a migrációkból és a kódból kiolvasott adatkezelést írják le.

### Kockázat / rollback
A szövegek vállalásokat tartalmaznak, ezeket a `docs/setup/website.md` sorolja fel. Visszavonás: a PR visszafordítása.

### DoD
- [ ] #1 Mindhárom oldal elkészül, telefonon és asztali gépen is olvasható.
- [ ] #2 A fióktörlési oldal az app nevével, az app nélkül is használható úttal és a megmaradó adatokkal készül.
- [ ] #3 Az üzemeltető adatai nem kerülnek a repóba, hiányos adattal nem készül közzétehető oldal.
- [ ] #4 A szövegek vállalásai le vannak írva.

## 🧪 Tesztállapot
Előnézeti és teljes építés, képernyőképek 390 és 1100 képpont szélességben.

## 🌍 Lokalizáció
Az oldalak magyar nyelvűek, az appban nincs új szöveg.

## 📎 Kapcsolódások
- `docs/setup/website.md`
- `docs/setup/beta_release.md`
- `docs/core_logic/account_deletion.md`
