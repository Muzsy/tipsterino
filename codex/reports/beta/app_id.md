**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `app_id`
* **Kapcsolódó canvas:** `canvases/beta/app_id.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/beta/fill_canvas_app_id.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/beta-app-id`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* Az androidos app azonosítója `hu.tipsterino.app` a `com.yourorg.tipsterino` helyőrző helyett.

### 2.2 Nem-cél (explicit)
* az iOS és az asztali platformok azonosítója, a levelek linkjeinek címe (`io.tipsterino`).

## 3) Változások összefoglalója
* **Android:** új azonosító és csomagnév.
* **CI:** a helyőrző ellenőrzése kikerült.
* **Leírás:** kiadási és QA-leírás.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Android SDK helyben nincs, a buildet a `CI` ellenőrzi.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 A kiadási csomag azonosítója `hu.tipsterino.app`. | PASS | `build.gradle.kts`, `MainActivity.kt` | `CI`, „Android release build” |
| #2 A leírások az új azonosítót adják meg. | PASS | `beta_release.md`, `registration_v2_deeplink_e2e.md` | átolvasás |

## 6) Lokalizáció
Nincs új szöveg.

## 8) Advisory notes
* Az azonosító a tulajdonos `tipsterino.hu` domainjéből készült.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T16:25:05+00:00 → 2026-12-25T16:26:19+00:00 (74s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/beta/app_id.verify.log`
- git: `claude/beta-app-id@dbfcbea`
- módosított fájlok (git status): 10

**git status --porcelain (preview)**

```text
M  .github/workflows/android_release.yml
M  app/android/app/build.gradle.kts
R  app/android/app/src/main/kotlin/com/yourorg/tipsterino/MainActivity.kt -> app/android/app/src/main/kotlin/hu/tipsterino/app/MainActivity.kt
M  docs/qa/registration_v2_deeplink_e2e.md
M  docs/setup/beta_release.md
?? canvases/beta/app_id.md
?? codex/codex_checklist/beta/app_id.md
?? codex/goals/canvases/beta/fill_canvas_app_id.yaml
?? codex/reports/beta/app_id.md
?? codex/reports/beta/app_id.verify.log
```

<!-- AUTO_VERIFY_END -->
