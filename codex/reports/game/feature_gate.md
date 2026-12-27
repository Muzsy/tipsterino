**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `feature_gate`
* **Kapcsolódó canvas:** `canvases/game/feature_gate.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_feature_gate.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-5br7ml`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* Kikapcsolt funkció oldala közvetlen címről se nyíljon meg.

### 2.2 Nem-cél (explicit)
* A csapatok oldalai (`TeamsGate`).

## 3) Változások összefoglalója
* **App:** közös `FeatureGate` a meccs, a bajnokság, a gép elleni játék és a barátok tippjei oldalán.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Widget-tesztek mind a négy oldalra.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `app_router.dart`, `feature_gate.dart` | Kikapcsolva a meccs és a bajnokság oldala a meccslistára visz. | `league_test.dart`, `match_page_test.dart` |
| #2 | PASS | `app_router.dart`, `feature_gate.dart` | Kikapcsolva a „Győzd le a gépet” és a barátok tippjei a kezdőlapra visznek. | `machine_test.dart`, `match_feed_test.dart` |
| #3 | PASS | `feature_gate.dart` | Bekapcsolva mindegyik oldal közvetlen címről is megnyílik. | `league_test.dart`, `match_page_test.dart`, `match_feed_test.dart` |

## 8) Advisory notes
* A csapatok oldalain továbbra is üzenet látszik, nem átirányítás.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T09:01:02+00:00 → 2026-12-27T09:02:42+00:00 (100s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/feature_gate.verify.log`
- git: `claude/project-thread-5br7ml@827e90b`
- módosított fájlok (git status): 12

**git diff --stat**

```text
 app/lib/src/app/router/app_router.dart             | 29 +++++++++++++++++-----
 .../presentation/screens/match_feed_screen.dart    | 23 +----------------
 app/test/widget/league_test.dart                   |  5 ++++
 app/test/widget/machine_test.dart                  |  8 ++++++
 app/test/widget/match_page_test.dart               |  5 ++++
 docs/core_logic/match_data.md                      |  2 +-
 6 files changed, 43 insertions(+), 29 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/app/router/app_router.dart
 M app/lib/src/features/match_feed/presentation/screens/match_feed_screen.dart
 M app/test/widget/league_test.dart
 M app/test/widget/machine_test.dart
 M app/test/widget/match_page_test.dart
 M docs/core_logic/match_data.md
?? app/lib/src/shared/widgets/feature_gate.dart
?? canvases/game/feature_gate.md
?? codex/codex_checklist/game/feature_gate.md
?? codex/goals/canvases/game/fill_canvas_feature_gate.yaml
?? codex/reports/game/feature_gate.md
?? codex/reports/game/feature_gate.verify.log
```

<!-- AUTO_VERIFY_END -->
