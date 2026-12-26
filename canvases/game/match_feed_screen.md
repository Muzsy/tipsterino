# Baráti meccskártyák képernyői

## 🎯 Funkció
Az app főoldalán és egy külön oldalon meccsenként egy kártya mutatja a barátok tippjeit, a kezdéstől felfordítva.

Nem cél: A jogi szövegek módosítása (Ákos jóváhagyására vár), a funkció bekapcsolása, hozzászólás, élő eredmény.

## 🧠 Fejlesztési részletek
* Főoldali blokk legfeljebb három kártyával, és az összes kártya oldala (`/friends-tips`).
* Kezdés előtt csak a tippelő barátok száma látszik, a kezdéskor a kártyák újratöltődnek.
* Kezdés után mindenki a tippje oszlopában, a helyes oszlop jelölve, alatta rövid összegzés; barát nélkül százalékos megoszlás.
* Barátra koppintva négy reakció vagy csevegés.
* Kapcsoló a beállításokban, és állandó tájékoztató sor az összes kártya oldalán.
* `feed_enabled` = 0 mellett semmi nem látszik belőle.
* A szabályok: `docs/core_logic/match_feed.md`.

## 🧪 Tesztállapot (DoD)
- [ ] #1 Kikapcsolva semmi nem látszik
- [ ] #2 Főoldali blokk és összes kártya
- [ ] #3 Rejtett tippek és felfordulás a kezdéskor
- [ ] #4 Összegzés és megoszlás
- [ ] #5 Reakció és visszavonás
- [ ] #6 Meghívó barát nélkül
- [ ] #7 Láthatóság kapcsolója
- [ ] #8 Esemény a reakciókról

## 🌍 Lokalizáció
Új kulcsok magyarul és angolul: `feed_*`, `settings_tips_shared*`, `event_reactions_*`.
