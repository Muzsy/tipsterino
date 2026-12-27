# Fehér képernyő helyett újratöltés

## 🎯 Funkció
Az iPhone kezdőképernyőjéről megnyitott oldal az alkalmazásváltóból visszatérve fehér maradt. Ilyenkor az oldal magától induljon újra, vagy kínáljon újratöltést.

## 🧠 Fejlesztési részletek
- Az iPhone-on történt hiba oka nem bizonyított, mert a weboldalnak nincs kérésnaplója. A kiadás nem okozhatta: az öt perccel később cserélődött.
- Előidézhető ok: a rendszer a háttérben elveszi az oldaltól a grafikus kapcsolatot (WebGL). A Flutter a Safariban használt rajzolási módban ebből nem áll helyre. Visszatéréskor az oldal újratöltődik.
- Másik lehetséges ok: a jelszó nélküli kérésre adott 401-es válasz üres volt.
- A töltőképernyő az első képkockáig megmarad. Hiba esetén azonnal, egyébként 20 másodperc után újratöltő gomb jelenik meg.

### Kockázat / rollback
Újratöltéskor a be nem küldött szöveg elvész. A PR visszafordítása.

### DoD
- [ ] #1 A grafikus kapcsolat elvesztése után az oldal ugyanazon a címen újraindul, háttérben csak visszatéréskor.
- [ ] #2 Kapcsolat nélkül, vagy ha fél percen belül megismétlődik, gomb jelenik meg végtelen újratöltés helyett.
- [ ] #3 Hiányzó vagy beragadt fájlnál is megjelenik a gomb.
- [ ] #4 A 401-es és az 5xx-es válasz nem üres, és a jelszókérés megmarad.

## 🧪 Tesztállapot
Próba Chromiumban a Safari rajzolási módjával, és a Caddyfile próbája Caddy 2.10.2-vel. iPhone-on nem próbált.

## 🌍 Lokalizáció
A szövegek az appon kívül jelennek meg, ezért a `startup-guard.js` és az `error.html` tartalmazza őket magyarul és angolul.

## 📎 Kapcsolódások
- `docs/setup/web_release.md`
