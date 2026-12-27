**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `web_launch_fixes`
* **Kapcsolódó canvas:** `canvases/web/web_launch_fixes.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/web/fill_canvas_web_launch_fixes.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-iye0q0`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* A böngészős verzió telefonos gyengéinek javítása az indulás előtt.

### 2.2 Nem-cél (explicit)
* Végleges logó, push értesítés, jogi szövegek.

## 3) Változások összefoglalója
* **Jelszó-visszaállítás:** a weboldalon kért link nem függ a kérő böngészőtől.
* **Router:** a munkamenet eseménye nem készít új routert.
* **Főoldal:** bezárható útmutató a kezdőképernyőre tételhez.
* **Web:** ikon iPhone-ra, a megosztott link előnézete.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Böngészős próba (Chromium, iPhone 14 és Pixel 7 méret) helyettesített Supabase-válaszokkal: a link az új jelszó űrlapját nyitja meg, az útmutató a megfelelő lépéseket mutatja, ikonról megnyitva nem látszik.
* Valódi iPhone-on nem próbált.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `recovery.html`, `password_reset_repository.dart` | `password_reset_repository_test.dart`; valódi levéllel: `password_reset_integration_test.dart` (CI) |
| #2 | PASS | `recovery.html` | a sablon futtatása mindkét címmel; `password_reset_integration_test.dart` (CI) |
| #3 | PASS | `app_router.dart` | `password_reset_test.dart`, `guest_routing_shells_test.dart`; a javítás nélkül az előbbi elbukik |
| #4 | PASS | `install_hint.dart`, `install_hint_provider.dart` | `install_hint_test.dart`, böngésző |
| #5 | PASS_WITH_NOTES | `app/web/index.html`, `app/web/icons/` | megnézve; csevegőappban csak az éles oldalon próbálható |

## 6) Lokalizáció
HU és EN kulcsok együtt bővültek.

## 8) Advisory notes
* Az ikon és az előnézeti kép ideiglenes, a cseréjük leírása: `docs/setup/web_release.md`.
* Az útmutató menüneveit („Főképernyőhöz adás”, „Hozzáadás a kezdőképernyőhöz”) valódi telefonon ellenőrizni kell.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T07:51:25+00:00 → 2026-12-27T07:52:40+00:00 (75s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/web/web_launch_fixes.verify.log`
- git: `claude/project-thread-iye0q0@a44f627`
- módosított fájlok (git status): 30

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  8 +++--
 app/lib/l10n/app_hu.arb                            |  8 +++--
 app/lib/l10n/app_localizations.dart                | 28 +++++++++++++--
 app/lib/l10n/app_localizations_en.dart             | 16 +++++++--
 app/lib/l10n/app_localizations_hu.dart             | 16 +++++++--
 app/lib/src/app/router/app_router.dart             |  4 ++-
 .../auth/data/password_reset_repository.dart       | 14 ++++++--
 .../screens/forgot_password_screen.dart            |  8 ++++-
 .../home/presentation/screens/home_screen.dart     |  2 ++
 app/pubspec.lock                                   |  2 +-
 app/pubspec.yaml                                   |  1 +
 .../password_reset_integration_test.dart           | 34 ++++++++++++++++++
 app/test/unit/password_reset_repository_test.dart  | 18 ++++++++++
 app/test/widget/guest_routing_shells_test.dart     | 40 ++++++++++++++++++++++
 app/test/widget/password_reset_test.dart           | 19 ++++++++--
 app/web/index.html                                 | 11 +++++-
 docs/setup/launch.md                               | 12 +++----
 docs/setup/web_release.md                          |  3 +-
 supabase/templates/recovery.html                   |  9 +++--
 19 files changed, 224 insertions(+), 29 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/app/router/app_router.dart
 M app/lib/src/features/auth/data/password_reset_repository.dart
 M app/lib/src/features/auth/presentation/screens/forgot_password_screen.dart
 M app/lib/src/features/home/presentation/screens/home_screen.dart
 M app/pubspec.lock
 M app/pubspec.yaml
 M app/test/integration/password_reset_integration_test.dart
 M app/test/unit/password_reset_repository_test.dart
 M app/test/widget/guest_routing_shells_test.dart
 M app/test/widget/password_reset_test.dart
 M app/web/index.html
 M docs/setup/launch.md
 M docs/setup/web_release.md
 M supabase/templates/recovery.html
?? app/lib/src/core/browser/
?? app/lib/src/features/home/presentation/state/install_hint_provider.dart
?? app/lib/src/features/home/presentation/widgets/
?? app/test/widget/install_hint_test.dart
?? app/web/icons/apple-touch-icon.png
?? app/web/icons/link-preview.png
?? canvases/web/web_launch_fixes.md
?? codex/codex_checklist/web/web_launch_fixes.md
?? codex/goals/canvases/web/fill_canvas_web_launch_fixes.yaml
?? codex/reports/web/web_launch_fixes.md
?? codex/reports/web/web_launch_fixes.verify.log
```

<!-- AUTO_VERIFY_END -->
