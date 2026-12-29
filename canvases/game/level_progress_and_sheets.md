# XP a profilon, könnyebben bezárható ablakok

## 🎯 Funkció
A játékos a profilján és a Szintjutalmak ablakban látja, hány XP-je van és mennyi kell még a következő szintig. Az alulról feljövő ablakok böngészőben is könnyen bezárhatók.

Nem cél: a szintek, az XP-értékek és a kezdőlapi profilkártya módosítása.

## 🧠 Fejlesztési részletek
- Az XP a `get_tasks` válaszából jön (`taskBoardProvider`), nincs új lekérdezés a szerveren.
- Három ablak (szintjutalmak, avatar, megjelenés) az oldal hasábján belül nyílt meg, ezért széles ablakban a hasáb melletti üres rész és a menü nem zárta be. A közös `showAppSheet()` a teljes ablak fölé teszi, címmel és bezárás gombbal.
- A bajnokságválasztó, a reakciók és a csapatchat menüje eddig is a teljes ablak fölött nyílt, ezek nem változnak.

### Kockázat / rollback
Csak megjelenés. Visszaállítás: a commit visszavonása.

### DoD
- [ ] #1 A profilon és a saját Szintjutalmak ablakban látszik az összes XP és a szintlépésig hiányzó XP.
- [ ] #2 Más játékos XP-je nem látszik.
- [ ] #3 A címes ablakokban van bezárás gomb, és az ablakon kívül bárhová, a menüre kattintva is bezárulnak.

## 🧪 Tesztállapot
`app/test/widget/profile_screens_test.dart`, `app/test/widget/level_rewards_test.dart`

## 🌍 Lokalizáció
Nincs új szöveg. A bezárás gomb feliratát a Flutter adja, minden nyelven.

## 📎 Kapcsolódások
- `docs/core_logic/xp_and_tasks.md`
- `docs/architect/style_guide.md`
