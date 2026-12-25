**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `legal_pages`
* **Kapcsolódó canvas:** `canvases/beta/legal_pages.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/beta/fill_canvas_legal_pages.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/project-thread-a4o1p7`
* **Fókusz terület:** Docs

## 2) Scope
### 2.1 Cél
* ÁSZF, adatkezelési tájékoztató és fióktörlési oldal a tipsterino.hu alá.

### 2.2 Nem-cél (explicit)
* közzététel, tárhely kiválasztása, az app módosítása.

## 3) Változások összefoglalója
* **Weboldal:** négy statikus oldal és építő szkript.
* **Dokumentáció:** a szövegek vállalásai és a hozzájuk tartozó beállítások.

## 4) Verifikáció
* `verify.sh`: helyben FAIL, mert a környezetben nincs Flutter (`flutter: not found`). Az app kódja nem változott, ugyanezt a `check.sh`-t a `CI` futtatja a PR-en.
* `build_site.py`: hiányos adattal hibával leáll, teljes adattal nem marad helyőrző.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Mindhárom oldal elkészül, telefonon és asztali gépen is olvasható. | PASS | `site/pages/` | képernyőképek 390 és 1100 képpontnál, nincs vízszintes görgetés |
| #2 A fióktörlési oldal teljesíti a Google Play feltételeit. | PASS | `site/pages/fioktorles.html` | összevetés a [követelménnyel](https://support.google.com/googleplay/android-developer/answer/13327111?hl=en) |
| #3 Az üzemeltető adatai nem kerülnek a repóba. | PASS | `.gitignore`, `scripts/build_site.py` | keresés a változásokban |
| #4 A szövegek vállalásai le vannak írva. | PASS | `docs/setup/website.md` | átolvasás |

## 6) Lokalizáció
Nincs új szöveg az appban.

## 8) Advisory notes
* A szövegeket jogász nem nézte át.
* A regisztráció 3. lépésében az ÁSZF és az adatkezelés neve nem nyitható meg, csak a beállításokból. Az elfogadás előtt elérhetővé kell tenni őket.
* A levélküldő és a tárhelyszolgáltató még nincs kiválasztva.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **FAIL**
- check.sh exit kód: `127`
- futás: 2026-12-25T16:31:40+00:00 → 2026-12-25T16:31:40+00:00 (0s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/beta/legal_pages.verify.log`
- git: `claude/project-thread-a4o1p7@dbfcbea`
- módosított fájlok (git status): 13

**git diff --stat**

```text
 .gitignore                          | 3 +++
 AGENTS.md                           | 1 +
 README.md                           | 1 +
 docs/core_logic/account_deletion.md | 4 ++--
 docs/setup/beta_release.md          | 8 ++++++--
 5 files changed, 13 insertions(+), 4 deletions(-)
```

**git status --porcelain (preview)**

```text
 M .gitignore
 M AGENTS.md
 M README.md
 M docs/core_logic/account_deletion.md
 M docs/setup/beta_release.md
?? canvases/beta/legal_pages.md
?? codex/codex_checklist/beta/legal_pages.md
?? codex/goals/canvases/beta/fill_canvas_legal_pages.yaml
?? codex/reports/beta/legal_pages.md
?? codex/reports/beta/legal_pages.verify.log
?? docs/setup/website.md
?? scripts/build_site.py
?? site/
```

**FAIL tail (utolsó ~60 sor a logból)**

```text
/home/claude/tipsterino/scripts/flutter.sh: line 38: exec: flutter: not found
```

<!-- AUTO_VERIFY_END -->
