**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `match_data`
* **Kapcsolódó canvas:** `canvases/game/match_data.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_match_data.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-5br7ml`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* Meccsadatok, tabella, góllövőlista és csapatcímerek letöltése, tárolása és megjelenítése, kapcsoló mögött.

### 2.2 Nem-cél (explicit)
* Meccslap képernyője, élő állás.

## 3) Változások összefoglalója
* **DB:** `clubs`, `fixture_details`, `league_tables`, három olvasó függvény, `sync-match-data` ütemezés.
* **Edge Function:** `details`, `tables` és `crests` feladat.
* **App:** bajnokság oldala, címer a `TeamPicture` helyén.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* `deno test` 2.9.10-zel és 2.1.4-gyel is átment.
* Helyi PostgreSQL 16 + PostgREST 14.1 + Edge Function mintaadattal végigfuttatva, a webes build böngészőben megnézve.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `fixtures_due_for_details()` és társai | Kikapcsolva nincs letöltés, és az appban semmi nem látszik. | `match_data_checks.sql`, `league_test.dart` |
| #2 | PASS | `claim_…_due()` | A letöltés csak esedékes meccset, tabellát, címert kér, egymás után kétszer nem. | `match_data_checks.sql` |
| #3 | PASS | `match_data_sync.ts` | A hibás vagy üres válasz a meglévő adatot nem rontja el. | `match_data_test.ts` |
| #4 | PASS | `league_screen.dart`, `look_picture.dart` | Bekapcsolva vendég is látja a tabellát, a góllövőket és a címereket; hiányzó címernél a rajzolt mez marad. | `league_test.dart`, böngészős próba |

## 8) Advisory notes
* Valódi API-válasszal a tabella és a góllövőlista még nem próbált, mert az ingyenes csomag nem adja.
* Az öngól csapata az API-ban ellenőrizendő, mielőtt a meccslap megjelenik.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T08:05:27+00:00 → 2026-12-27T08:07:01+00:00 (94s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/match_data.verify.log`
- git: `claude/project-thread-5br7ml@f06d044`
- módosított fájlok (git status): 5

**git status --porcelain (preview)**

```text
?? canvases/game/match_data.md
?? codex/codex_checklist/game/match_data.md
?? codex/goals/canvases/game/fill_canvas_match_data.yaml
?? codex/reports/game/match_data.md
?? codex/reports/game/match_data.verify.log
```

<!-- AUTO_VERIFY_END -->
