**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `legal_games`
* **Kapcsolódó canvas:** `canvases/docs/legal_games.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/docs/fill_canvas_legal_games.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-5br7ml`
* **Fókusz terület:** Docs

## 2) Scope
### 2.1 Cél
* A három jogi oldal leírja az új játékfunkciókat, az Ákos által jóváhagyott szöveggel.

### 2.2 Nem-cél (explicit)
* A funkciók bekapcsolása, jogászi átnézés.

## 3) Változások összefoglalója
* `site/pages/adatkezeles.html`: 2., 4., 5. és 7. pont.
* `site/pages/fioktorles.html`: mi törlődik.
* `site/pages/aszf.html`: 4., 7., 10. és 12. pont.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* `./scripts/build_site.py --preview` lefut.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 A játékok és a meccslap szövege a három oldalon | PASS | `site/pages/` | összevetés a jóváhagyott szöveggel |
| #2 A csapatmeghívás szövege a három oldalon | PASS | `site/pages/` | összevetés a jóváhagyott szöveggel |
| #3 Az oldalak előnézete felépül | PASS | `scripts/build_site.py` | `build_site.py --preview` |

## 8) Advisory notes
* A csapatmeghívás a jóváhagyáskor még külön PR-ben volt (74); a szöveg előre leírja.
* Közzétételkor új `EFFECTIVE_DATE` kell.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T09:11:09+00:00 → 2026-12-27T09:12:51+00:00 (102s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/docs/legal_games.verify.log`
- git: `claude/project-thread-5br7ml@abc6377`
- módosított fájlok (git status): 8

**git diff --stat**

```text
 site/pages/adatkezeles.html | 16 +++++++++++++---
 site/pages/aszf.html        | 18 ++++++++++++------
 site/pages/fioktorles.html  |  3 +++
 3 files changed, 28 insertions(+), 9 deletions(-)
```

**git status --porcelain (preview)**

```text
 M site/pages/adatkezeles.html
 M site/pages/aszf.html
 M site/pages/fioktorles.html
?? canvases/docs/legal_games.md
?? codex/codex_checklist/docs/legal_games.md
?? codex/goals/canvases/docs/fill_canvas_legal_games.yaml
?? codex/reports/docs/legal_games.md
?? codex/reports/docs/legal_games.verify.log
```

<!-- AUTO_VERIFY_END -->
