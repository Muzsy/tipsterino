**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `four_more_looks`
* **Kapcsolódó canvas:** `canvases/design/four_more_looks.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/design/fill_canvas_four_more_looks.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-mf3605`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* A Matricás és a Lelátó mellett a felhasználó a Gombfoci, a Képregény, a Játékterem és a Letisztult kinézetet is választhatja, világos és sötét módban. Ákos döntése, 2026-12-27.

### 2.2 Nem-cél (explicit)
* Az elrendezés változtatása, az alapértelmezett kinézet cseréje.

## 3) Változások összefoglalója
* Négy új `LookStyle` a `looks/` mappában, saját palettával, betűkkel, csapatrajzzal, képekkel és avatarokkal.
* `LookStyle.outlineWidth`: vonal a fő gombok és a `HeroBox` körül. `LookStyle.displayScale`: a címbetű méretének kiegyenlítése.
* Az új betűk csak latin betűket tartalmaznak, összesen 1 MB, mert a böngésző induláskor mindet letölti.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A fő képernyők képei átnézve mind a négy kinézetben, 390 és 1360 képpont szélesen, a fontosabbak sötét módban is.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Mind a négy kinézet választható, és minden rajza megvan | PASS | `app/lib/src/shared/theme/app_look.dart` | `look_test.dart` |
| #2 Minden szöveg kontrasztja legalább 4,5:1 világos és sötét módban | PASS | `app/lib/src/shared/theme/looks/` | `look_test.dart` |
| #3 A kinézetek és az avatarok neve magyarul és angolul is megvan | PASS | `app/lib/src/shared/theme/look_labels.dart` | `look_test.dart`, `l10n_test.dart` |

## 6) Lokalizáció
Új kulcsok: `look_*` és `avatar_<kinézet>_*`, magyarul és angolul.

## 8) Advisory notes
* Valódi telefonon még nem próbáltuk.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T07:39:53+00:00 → 2026-12-27T07:41:10+00:00 (77s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/design/four_more_looks.verify.log`
- git: `claude/project-thread-mf3605@3165a59`
- módosított fájlok (git status): 30

**git status --porcelain (preview)**

```text
M  app/fonts/BricolageGrotesque-Bold.ttf
M  app/fonts/BricolageGrotesque-ExtraBold.ttf
A  app/fonts/Cabin-Bold.ttf
R  app/fonts/SourceSans3-OFL.txt -> app/fonts/Cabin-OFL.txt
A  app/fonts/Cabin-Regular.ttf
A  app/fonts/Cabin-SemiBold.ttf
M  app/fonts/ChakraPetch-Bold.ttf
M  app/fonts/ChakraPetch-Regular.ttf
M  app/fonts/ChakraPetch-SemiBold.ttf
M  app/fonts/ComicNeue-Bold.ttf
M  app/fonts/ComicNeue-Regular.ttf
M  app/fonts/Figtree-Bold.ttf
M  app/fonts/Figtree-Regular.ttf
M  app/fonts/Figtree-SemiBold.ttf
M  app/fonts/Jersey15-Regular.ttf
M  app/fonts/Kanit-BoldItalic.ttf
M  app/fonts/Kanit-ExtraBoldItalic.ttf
M  app/fonts/Rokkitt-Bold.ttf
M  app/fonts/Rokkitt-ExtraBold.ttf
D  app/fonts/SourceSans3-Bold.ttf
D  app/fonts/SourceSans3-Regular.ttf
D  app/fonts/SourceSans3-SemiBold.ttf
M  app/lib/src/shared/theme/looks/buttons_look.dart
M  app/pubspec.yaml
A  canvases/design/four_more_looks.md
A  codex/codex_checklist/design/four_more_looks.md
A  codex/reports/design/four_more_looks.md
M  docs/architect/style_guide.md
?? codex/goals/canvases/ui/
?? codex/reports/design/four_more_looks.verify.log
```

<!-- AUTO_VERIFY_END -->
