# Ranglista, szerveroldal

## 🎯 Funkció
Heti, havi és összesített ranglista a lezárt szelvények nettó eredményéből, mindenkire vagy csak a barátokra.

Nem cél: képernyő, csapatranglista, jutalom a helyezésért.

## 🧠 Fejlesztési részletek
- Szabályok és válasz: `docs/core_logic/leaderboard.md`.
- A rangsorolás felhasználólistát kap, így a csapatranglista később ugyanerre épül.

### Kockázat / rollback
Új függvények és egy index, meglévő adatot nem módosít. Visszavonás: a három függvény és az index eldobása.

### DoD
- [ ] #1 Az összegek egyeznek a szelvényekkel és a profil statisztikájával.
- [ ] #2 A sorrend, a holtverseny és a legkisebb szelvényszám a leírás szerint működik.
- [ ] #3 A hét és a hónap magyar idő szerint vált, óraátállításkor is.
- [ ] #4 A letiltott és a privát felhasználó csak ott látszik, ahol szabad.
- [ ] #5 A saját sor az első 100-on kívül is megjön, egyenleg nincs a válaszban.

## 🧪 Tesztállapot
`supabase/sql_checks/leaderboard_checks.sql`

## 🌍 Lokalizáció
Nincs új szöveg.

## 📎 Kapcsolódások
- `docs/data_model/profile_stats_doc.md`
- `docs/data_model/blocks_and_reports_doc.md`
