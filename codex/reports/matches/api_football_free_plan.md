**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `api_football_free_plan`
* **Kapcsolódó canvas:** `canvases/matches/api_football_free_plan.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/matches/fill_canvas_api_football_free_plan.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/project-thread-a9lti9`
* **Fókusz terület:** Edge Function, helyi scriptek

## 2) Scope
### 2.1 Cél
* Meccsek és oddsok betöltése ingyenes kulccsal, helyi teszteléshez.

### 2.2 Nem-cél (explicit)
* Éles használat ingyenes kulccsal, eredmények, elszámolás.

## 3) Változások összefoglalója
* **Edge Function:** `free_plan_source.ts`, a kiválasztása az `index.ts`-ben, meccsenkénti odds az `api_football.ts`-ben.
* **Script:** `sync_fixtures.sh` hosszabb várakozással és 6 óránkénti ütemezéssel.

## 4) Verifikáció
* `./scripts/verify.sh --report codex/reports/matches/api_football_free_plan.md`: lásd az automatikus blokkot.
* `./scripts/check_functions.sh`: PASS, 11 teszt. Típusellenőrzés a helyi Supabase által használt Deno 2.1.4-gyel is PASS.
* A csomag korlátai 8 valódi hívással lettek kimérve.
* **Kimaradt:** teljes betöltés valódi kulccsal. Kockázat: eltérő válasz vagy időtúllépés. Pótlás: próbabetöltés a helyi stacken.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 Csak engedett kérések | PASS | `supabase/functions/sync-fixtures/free_plan_source.ts` | Más napra nem kérdez, az `ids` helyett a napokból szűr. | `free_plan_source_test.ts` |
| #2 Legfeljebb 14 kérés, percenként 10 alatt | PASS | `supabase/functions/sync-fixtures/free_plan_source.ts` | 2 nap és 12 odds; hibás szerverválasznál egy ismétlés jöhet. | `free_plan_source_test.ts` |
| #3 Napi 100 alatt | PASS | `scripts/sync_fixtures.sh` | 6 óránként egy futás. | számítás: 4 × 14 = 56 |
| #4 A Pro csomag változatlan | PASS | `supabase/functions/sync-fixtures/index.ts` | Csak a `free` érték kapcsol át. | `sync_test.ts` |

## 6) Lokalizáció
Nincs új szöveg.

## 8) Advisory notes
* Távoli projektben az ütemezés 30 perces marad, ott ingyenes kulcs nem használható.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T13:41:20+00:00 → 2026-12-25T13:42:15+00:00 (55s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/matches/api_football_free_plan.verify.log`
- git: `claude/project-thread-a9lti9@741581a`
- módosított fájlok (git status): 12

**git status --porcelain (preview)**

```text
A  canvases/matches/api_football_free_plan.md
A  codex/codex_checklist/matches/api_football_free_plan.md
A  codex/goals/canvases/matches/fill_canvas_api_football_free_plan.yaml
A  codex/reports/matches/api_football_free_plan.md
M  docs/setup/fixtures_sync.md
M  scripts/sync_fixtures.sh
M  supabase/functions/.env.example
M  supabase/functions/sync-fixtures/api_football.ts
A  supabase/functions/sync-fixtures/free_plan_source.ts
A  supabase/functions/sync-fixtures/free_plan_source_test.ts
M  supabase/functions/sync-fixtures/index.ts
?? codex/reports/matches/api_football_free_plan.verify.log
```

<!-- AUTO_VERIFY_END -->
