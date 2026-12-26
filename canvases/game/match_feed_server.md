# Meccskártyák a barátok tippjeivel – szerver

## 🎯 Funkció
Meccsenként egy kártya, amelyen a kezdéskor kiderül, melyik barát mire tippelt. Terv és döntések: https://claude.ai/artifact/Lrkw14qLZotcHrqdJDpg6X

Nem cél: képernyő, az adatkezelési tájékoztató módosítása, bekapcsolás.

## 🧠 Fejlesztési részletek
A szabályok: `docs/core_logic/match_feed.md`. Kikapcsolva kerül ki (`feed_enabled = 0`).

## 🧪 Tesztállapot (DoD)
- [ ] #1 Kikapcsolva semmit nem ad, és a bekapcsolás előtti tipp később sem jelenik meg
- [ ] #2 A kezdés előtt csak a barátok száma megy ki, utána a tippjük; tét és nyeremény soha
- [ ] #3 Kikapcsolható megosztás; tiltás és barátság vége elrejt
- [ ] #4 Reakciók, naponta egy eseménnyel
- [ ] #5 Névtelen megoszlás csak elég tippelőnél

## 🌍 Lokalizáció
Nincs új szöveg.
