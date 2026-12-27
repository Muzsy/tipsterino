# A manifest betöltése a jelszóval védett próbaoldalon

## 🎯 Funkció
A böngésző a `manifest.json` fájlt azonosítás nélkül kérte le, ezért a próbaoldalon 401-et kapott. iPhone-on értesítés csak a manifest szerint telepített oldalon működik.

## 🧠 Fejlesztési részletek
`crossorigin="use-credentials"` a manifest hivatkozásán. A nyilvános oldalon nem változtat semmin.

### Kockázat / rollback
A PR visszafordítása.

### DoD
- [ ] #1 Jelszóval védett oldalon a manifest betöltődik.

## 🧪 Tesztállapot
Próba Chromiumban, jelszóval védett helyi oldalon.

## 🌍 Lokalizáció
Nincs új kulcs.

## 📎 Kapcsolódások
- `docs/core_logic/push.md`
