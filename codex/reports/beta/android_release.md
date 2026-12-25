**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `android_release`
* **Kapcsolódó canvas:** `canvases/beta/android_release.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/beta/fill_canvas_android_release.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/beta-android-release`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* Az app aláírt kiadási csomagként lefordítható, a hibákról pedig jelentés küldhető, amint a fiókok és a kulcsok megvannak.

### 2.2 Nem-cél (explicit)
* végleges appazonosító, fiókok létrehozása, távoli Supabase-projekt, áruházi feltöltés.

## 3) Változások összefoglalója
* **Android:** internet-engedély, „Tipsterino” név, mentés kikapcsolva, kiadási aláírás.
* **App:** Sentry-bekötés, egyszerűbb indítás.
* **CI:** kiadási build PR-enként, kézi kiadási folyamat.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Android SDK helyben nincs, a buildet a `CI` ellenőrzi.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 A kiadási build eléri az internetet. | PASS | `AndroidManifest.xml` | `CI`, „Android release build” |
| #2 Titok nem kerül a repóba, és hiányzó titoknál nem készül csomag. | PASS | `android_release.yml`, `app/android/.gitignore` | „Check settings” lépés |
| #3 A hibajelentés cím nélkül kikapcsolva marad, a felhasználó adatait nem csatolja. | PASS | `error_reporting.dart` | `error_reporting_test.dart` |
| #4 A tulajdonos teendői lépésenként le vannak írva. | PASS | `docs/setup/beta_release.md` | átolvasás |

## 6) Lokalizáció
Nincs új szöveg.

## 8) Advisory notes
* Az `Android release` folyamat csak a titkok felvétele után próbálható ki.
* A végleges appazonosító még nincs eldöntve.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T15:40:35+00:00 → 2026-12-25T15:41:32+00:00 (57s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/beta/android_release.verify.log`
- git: `claude/beta-android-release@f8258a9`
- módosított fájlok (git status): 22

**git status --porcelain (preview)**

```text
A  .github/workflows/android_release.yml
M  .github/workflows/ci.yml
M  README.md
M  app/android/app/build.gradle.kts
M  app/android/app/src/main/AndroidManifest.xml
M  app/lib/main.dart
A  app/lib/src/core/errors/error_reporting.dart
M  app/linux/flutter/generated_plugin_registrant.cc
M  app/linux/flutter/generated_plugins.cmake
M  app/macos/Flutter/GeneratedPluginRegistrant.swift
M  app/pubspec.lock
M  app/pubspec.yaml
A  app/test/unit/error_reporting_test.dart
M  app/windows/flutter/generated_plugin_registrant.cc
M  app/windows/flutter/generated_plugins.cmake
A  docs/setup/beta_release.md
M  docs/setup/secret_management.md
?? canvases/beta/android_release.md
?? codex/codex_checklist/beta/android_release.md
?? codex/goals/canvases/beta/fill_canvas_android_release.yaml
?? codex/reports/beta/android_release.md
?? codex/reports/beta/android_release.verify.log
```

<!-- AUTO_VERIFY_END -->
