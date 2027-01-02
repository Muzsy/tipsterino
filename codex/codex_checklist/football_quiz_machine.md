# Focikvíz a gép ellen – ellenőrzőlista

## Dry Run

- [x] A meglévő Focikvíz migrációk, RPC-k, SQL ellenőrzések és Flutter felületek azonosítva.
- [x] A canvas és a goal felsorolja az összes érintett adatbázis-, Flutter-, lokalizációs és dokumentációs fájlt.
- [x] A szerveroldali változtatás kizárólag bővítő, a meglévő RPC-k és baráti kihívások változatlanul működnek.
- [x] Új kapcsoló (`football_quiz_machine_enabled`, alapérték 0, tesztelői állással) mögé kerül.

## DoD

- [x] Adatbázis-migráció (sorsolt erősség, nehézségalapú gépi válasz, hirtelen halál, napi limit) és SQL check zöld.
- [x] Gépkártya a Focikvíz kezdőképernyőjén, hirtelen halál nézet, eredmény + gépi válasz visszanézés, HU/EN szövegek.
- [x] Teljes repo gate (`verify.sh`), GitHub CI és tesztoldali mobil ellenőrzés átment.
