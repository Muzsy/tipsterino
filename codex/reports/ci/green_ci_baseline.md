**FAIL** (ideiglenes: a `CI - DB` eredménye még hiányzik)

## 1) Meta
* **Task slug:** `green_ci_baseline`
* **Kapcsolódó canvas:** `canvases/ci/green_ci_baseline.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/ci/fill_canvas_green_ci_baseline.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/project-thread-hm4nw3`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* A `CI` és a `CI - DB` folyamat legyen zöld.

### 2.2 Nem-cél (explicit)
* Flutter-csomagok frissítése.

## 3) Változások összefoglalója
* **UI:** `chat_screen.dart` (a küldés gomb üres mezőnél inaktív), `events_inbox_screen.dart` (elavult hívás cseréje).
* **Tesztek:** `chat_screen_test.dart`, `friends_screen_test.dart`, `bonus_rpc_integration_test.dart`, `chat_integration_test.dart`, `test/support/live_supabase.dart`, `dart_test.yaml`.
* **CI / Docs:** `ci.yml`, `ci_db.yml`, `scripts/check.sh`, `docs/qa/db_checks.md`, `docs/qa/testing_guidelines.md`.

## 4) Verifikáció
* `./scripts/verify.sh --report codex/reports/ci/green_ci_baseline.md`: lásd az automatikus blokkot.
* Az élő tesztek helyben nem futottak, mert a Supabase képei a fejlesztői környezetből nem tölthetők le. A `CI - DB` futtatja őket.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 `check.sh` Supabase nélkül lefut | PASS | `scripts/check.sh:L8-L9` | A `live-supabase` tesztek kimaradnak. | `verify.sh` |
| #2 Az élő tesztek a DB-s CI-ben futnak | PASS | `.github/workflows/ci_db.yml` utolsó három lépése | Bónusz- és friends/chat tesztek. | `CI - DB` |
| #3 Nincs Node 20-as lépés | PASS | `.github/workflows/ci.yml`, `ci_db.yml` | A checkout Node 24-re épül, a másik kettő összetett action. | action.yml fájlok |
| #4 Mindkét folyamat zöld | FÜGGŐBEN (CI fut) | https://github.com/Muzsy/tipsterino/pull/16 | A pull request ellenőrzései. | GitHub Actions |

## 8) Advisory notes
* A `ci_db.yml` Linux desktop csomagjaira a mostani tesztekhez nincs szükség; elhagyásuk rövidítené a futást.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T12:18:27+00:00 → 2026-12-25T12:19:01+00:00 (34s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/ci/green_ci_baseline.verify.log`
- git: `claude/project-thread-hm4nw3@aed5363`
- módosított fájlok (git status): 8

**git status --porcelain (preview)**

```text
?? canvases/ci/green_ci_baseline.md
?? canvases/friends/
?? codex/codex_checklist/ci/green_ci_baseline.md
?? codex/codex_checklist/friends/
?? codex/goals/canvases/ci/fill_canvas_green_ci_baseline.yaml
?? codex/goals/canvases/friends/
?? codex/reports/ci/green_ci_baseline.md
?? codex/reports/friends/
```

<!-- AUTO_VERIFY_END -->
