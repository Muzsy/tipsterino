# Értesítés bekapcsolása, jogi szöveg

## 🎯 Funkció
A bezárt oldal melletti értesítés bekapcsolása az Ákos által 2026-12-27-én jóváhagyott jogi szöveggel.

## 🧠 Fejlesztési részletek
Új sor és mondatok az adatkezelési tájékoztatóban, új pont a fióktörlési oldalon, `push_enabled` = 1.

### Kockázat / rollback
A `push_enabled` 0-ra állítása azonnal kikapcsolja.

### DoD
- [ ] #1 A jóváhagyott szöveg szó szerint szerepel a két oldalon.
- [ ] #2 A `push_enabled` értéke 1.

## 🧪 Tesztállapot
Oldalépítés, `push_checks.sql`, `check_push.sh`.

## 🌍 Lokalizáció
Nincs új kulcs.

## 📎 Kapcsolódások
- `docs/core_logic/push.md`
