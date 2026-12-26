# Ranglista csak bejelentkezve, jogi szövegek frissítése

## 🎯 Funkció
A ranglistát csak bejelentkezett felhasználó látja, és a jogi oldalak leírják a játékfunkciókat.

Nem cél: A ranglista képernyőjének vendégnézete, az elfogadott változat nyilvántartása.

## 🧠 Fejlesztési részletek
- Szabályok: `docs/core_logic/leaderboard.md`.
- A jogi szöveget az üzemeltető 2026-12-26-án jóváhagyta.

### Kockázat / rollback
Az app vendégként hibát kap, amíg a képernyő nem igazodik. Visszavonás: a korábbi függvény és a vendég `grant` visszaállítása.

### DoD
- [ ] #1 Vendég sem jogosultsággal, sem közvetlen hívással nem kap ranglistát.
- [ ] #2 Bejelentkezve a ranglista tartalma változatlan.
- [ ] #3 Az adatkezelési, az ÁSZF- és a fióktörlési oldal a jóváhagyott szöveget tartalmazza.

## 🧪 Tesztállapot
`supabase/sql_checks/leaderboard_checks.sql`

## 🌍 Lokalizáció
Nincs új appszöveg.

## 📎 Kapcsolódások
- `docs/setup/website.md`
- `docs/core_logic/leaderboard.md`
