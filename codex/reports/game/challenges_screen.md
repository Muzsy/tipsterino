**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `challenges_screen`
* **Kapcsolódó canvas:** `canvases/game/challenges_screen.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_challenges_screen.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-mf3605`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* A felhasználó az appban kihívhat egy barátot, válaszolhat a kihívásra, és követheti az eredményt.

### 2.2 Nem-cél (explicit)
* csapatkihívás, idegenek kihívása, TippCoin-tét.

## 3) Változások összefoglalója
* Kihívások (`/challenges`): nyitott és lezárt lista, új kihívás gombbal. A profilról, a főoldalról és az értesítésből nyílik.
* Új kihívás: barát, majd 3–5 meccs a saját tippekkel. A barát profiljáról az első lépés kimarad.
* Egy kihívás: elfogadás tippekkel, elutasítás megerősítés után, a tippek módosítása a határidőig, majd pontok és mindkét fél tippje. A másik tippje a kezdésig rejtett, ezt a szerver tartja vissza.
* Elveszett válasznál az újabb próbálkozás ugyanazzal a kérésazonosítóval megy, így nem jön létre két kihívás.
* A meccskártya kerete és a tippgombok közös elemek lettek (`MatchFrame`, `OutcomeButtons`).
* A szabályok és a válasz: `docs/core_logic/challenges.md`.
* A ranglistát Ákos döntése szerint csak bejelentkezett felhasználó látja: a vendég a képernyőn belépést kap, a főoldalán nincs ranglista.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A képernyők képe mindkét kinézetben, 390 képpont szélesen átnézve.
* Valódi Supabase-zel nem próbált; a válasz szerkezete a migrációból való.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Kihívás indítása | PASS | `new_challenge_screen.dart` | `challenges_test.dart` |
| #2 Elfogadás, módosítás, elutasítás | PASS | `challenge_screen.dart` | `challenges_test.dart` |
| #3 Eredmény és rejtett tipp | PASS | `challenge_screen.dart` | `challenges_test.dart` |
| #4 Lista, üres és hibás állapot | PASS | `challenges_screen.dart` | `challenges_test.dart` |
| #5 Értesítésből megnyílik | PASS | `events_inbox_screen.dart` | `events_inbox_filter_test.dart` |
| #6 Vendég nem lát ranglistát | PASS | `leaderboard_screen.dart` | `leaderboard_test.dart` |

## 6) Lokalizáció
Új kulcsok magyarul és angolul: `challenges_*`, `leaderboard_guest_notice`.

## 8) Advisory notes
* A lista a legutóbbi 100 lezárt kihívást mutatja.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T19:53:52+00:00 → 2026-12-26T19:55:14+00:00 (82s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/challenges_screen.verify.log`
- git: `local/challenge@d4bf81b`
- módosított fájlok (git status): 2

**git diff --stat**

```text
 app/test/widget/leaderboard_test.dart           |   3 +-
 codex/reports/game/challenges_screen.verify.log | 568 +++++++++++-------------
 2 files changed, 273 insertions(+), 298 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/test/widget/leaderboard_test.dart
 M codex/reports/game/challenges_screen.verify.log
```

<!-- AUTO_VERIFY_END -->
