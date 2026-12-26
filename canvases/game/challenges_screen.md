# Baráti kihívás képernyői

## 🎯 Funkció
A felhasználó az appban kihívhat egy barátot, válaszolhat a kihívásra, és követheti az eredményt.

Nem cél: csapatkihívás, idegenek kihívása, TippCoin-tét.

## 🧠 Fejlesztési részletek
* Kihívások (`/challenges`): nyitott és lezárt lista, új kihívás gombbal. A profilról, a főoldalról és az értesítésből nyílik.
* Új kihívás: barát, majd 3–5 meccs a saját tippekkel. A barát profiljáról az első lépés kimarad.
* Egy kihívás: elfogadás tippekkel, elutasítás megerősítés után, a tippek módosítása a határidőig, majd pontok és mindkét fél tippje. A másik tippje a kezdésig rejtett, ezt a szerver tartja vissza.
* Elveszett válasznál az újabb próbálkozás ugyanazzal a kérésazonosítóval megy, így nem jön létre két kihívás.
* A meccskártya kerete és a tippgombok közös elemek lettek (`MatchFrame`, `OutcomeButtons`).
* A szabályok és a válasz: `docs/core_logic/challenges.md`.
* A ranglistát Ákos döntése szerint csak bejelentkezett felhasználó látja: a vendég a képernyőn belépést kap, a főoldalán nincs ranglista.

## 🧪 Tesztállapot (DoD)
- [ ] #1 Kihívás indítása
- [ ] #2 Elfogadás, módosítás, elutasítás
- [ ] #3 Eredmény és rejtett tipp
- [ ] #4 Lista, üres és hibás állapot
- [ ] #5 Értesítésből megnyílik
- [ ] #6 Vendég nem lát ranglistát

## 🌍 Lokalizáció
Új kulcsok magyarul és angolul: `challenges_*`, `leaderboard_guest_notice`.
