# Focikvíz asztali elrendezés és kártya-grafika – ellenőrzőlista

## Dry Run

- [x] `SceneGround` kapott sugárminta `errorBuilder` fallbacket a `pattern.webp` hibás betöltése esetére.
- [x] `FootballQuizArtwork` kiemelve és megjelenítve a kérdéskártyán (asztalon és normál mobilon).
- [x] `700px` felett kétoszlopos asztali elrendezés és teljes szélességű eredményjelző beépítve.

## DoD

- [x] Asztali (`1280×720`) nézetben kétoszlopos a Focikvíz, látszik a kártya mintája és grafikája, a megoldáskártya és a válaszok egymás mellett vannak.
- [x] Mobil (`390×790`, `320×790`) nézetben továbbra is görgetés- és overflow-mentes a játék.
- [x] Teljes repo gate (`verify.sh`), GitHub CI és tesztoldali ellenőrzés átment.
