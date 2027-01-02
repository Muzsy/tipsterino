# Focikvíz a gép ellen, hirtelen halállal

A Focikvíz kezdőképernyőjén a többi gyors játékhoz hasonlóan elérhető a gép elleni játék. A játékos öt kérdésre válaszol, a gép válaszait a szerver sorsolt napi/meccserősség és a kérdés nehézsége alapján dönti el a kérdés sorsolásakor.

- **Kapcsoló és napi korlát:** külön kapcsoló (`football_quiz_machine_enabled`, 0/1/2, alapérték 0) és napi limit (`football_quiz_machine_per_day = 3`, klubtagnak `member_football_quiz_machine_per_day = 10`).
- **Hirtelen halál:** ha az ötödik kérdés után döntetlen az állás, a szerver egy-egy új, a játékban még nem szereplő kérdést ad hozzá, amíg különbség nem alakul ki (legfeljebb 10 ráadáskérdésig, vagy amíg van ki nem osztott kérdés; ha akkor is egyenlő, döntetlennel zárul).
- **Jutalom és szabályok:** közös napi első győzelmi XP (`penalty_first_win_xp`) és heti TippDuck keret (`shop_penalties_per_week`), a meglévő baráti kihívások és RPC-aláírások változtatása nélkül.
- **Felület:** a `QuickGameOpponents` gépkártyájával indul, a játék közben jelzi a hirtelen halált és az állást, lezárás után megmutatja a gép pontszámát, a helyes válaszokat, a gép tippjeit és a magyarázatokat.
