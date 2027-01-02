# Focikvíz megoldáskártya – manuális Következő gomb a jobb alsó sarokban

## Cél

A Focikvíz gép elleni módban a válaszlehetőségek feletti, görgetésmentes megoldáskártyából kivesszük az időzített 4 másodperces automatikus továbblépést és a visszaszámláló csíkot, és a kártya jobb alsó sarkába egy kompakt `Következő` (az utolsó kérdés után `Eredmény`) gombot helyezünk.

## Követelmények

- A 4 másodperces automata időzítő (`_revealTimer`, `revealDuration`) és a kártya tetején lévő `LinearProgressIndicator` visszaszámláló csík teljes eltávolítása.
- A megoldáskártya továbbra is helyben, a 4 válaszlehetőség felett jelenik meg (`MoreLessLayout`, görgetés nélkül).
- A kártya jobb alsó sarkában egy kompakt `FilledButton.icon` (`Következő →` / `Next →`, illetve a befejező körnél `Eredmény →` / `See result →`) léptet a következő kérdésre, hirtelen halál átvezetőre vagy a végeredményképernyőre.
- Tesztek (`football_quiz_test.dart`), lokalizáció (`app_hu.arb`, `app_en.arb`) és dokumentáció (`docs/core_logic/football_quiz.md`) frissítése.
