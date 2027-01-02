**PASS**

## Meta

- Task slug: `football_quiz_desktop_layout`
- Canvas: `canvases/football_quiz_desktop_layout.md`
- Goal: `codex/goals/canvases/fill_canvas_football_quiz_desktop_layout.yaml`
- Dátum: 2027-01-02
- Kiadott commit: `a5f674a` (`20270102T154624Z-a5f674a` a `teszt.tipsterino.hu`-n)
- Fókusz: Focikvíz asztali kétoszlopos elrendezés, kvíz-illusztráció és háttérminta-fallback

## Scope

A Focikvíz `700px` feletti asztali nézetben a többi gyors játék mintájára kétoszlopos elrendezésre vált (balra az arányos kérdés-/megoldáskártya a Focikvíz grafikával, jobbra a 4 válaszgomb), teljes szélességű eredményjelzővel; a `SceneGround` pedig sugárminta-fallbacket kap a `pattern.webp` esetleges betöltési hibája esetére.

## Változások

- `scene.dart`: `SceneGround` `Image.asset` `errorBuilder` (`_FallbackRaysPainter`).
- `football_quiz_poster.dart`: `FootballQuizArtwork` kiemelve.
- `football_quiz_game_screen.dart`: `CrossAxisAlignment.stretch`, `isWide` (`>= 700px`) kétoszlopos elrendezés, `FootballQuizArtwork` a kérdéskártyán.
- `football_quiz_test.dart`, `docs/core_logic/football_quiz.md`: frissítve.

## Verifikáció

- `./scripts/flutter.sh analyze` (0 hiba) + `./scripts/flutter.sh test test/widget/football_quiz_test.dart` (6/6 zöld, benne az új `760×720` asztali kétoszlopos teszt).
- `./scripts/verify.sh --report codex/reports/football_quiz_desktop_layout.md`: **PASS** (`check.sh` exit code `0`, 880/880 teszt zöld).
- GitHub Actions `CI` (`53318928497`): **PASS**; `CI - DB` (`53318928462`): **PASS**.
- Staging kiadás: `TIPSTERINO_HOST=alterward-new ./scripts/vps_release.sh teszt` → `20270102T154624Z-a5f674a`, `https://teszt.tipsterino.hu/version.json` → `a5f674a`, `teszt` HTTP `200`, `alterward.com` HTTP `200`.
- Asztali és mobil ellenőrzés (`teszt.tipsterino.hu`, `teszt_bagoly`, `comic` kinézet, Playwright egyetlen tartós sessionben):
  - Asztali `1280×760`: teljes szélességű eredményjelző, kétoszlopos elrendezés (`twoColumn: true`, `promptRight=698 < optLeft=832`), látható napsugár+pötty háttérminta és `FootballQuizArtwork`, megoldáskártya a bal oszlopban a jobb alsó `Következő →` gombbal (`nextInLeftColumn: true`), válaszok jobb oldalt.
  - Mobil `390×790` és `320×790`: görgetés- és overflow-mentes (`allFitNoScroll: true`, `overflow320: false`), látható kvíz-illusztráció és minta, `0` konzol-/layout-hiba.

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| Asztali kétoszlopos elrendezés, grafika és háttérminta | `football_quiz_game_screen.dart`, `scene.dart`, `football_quiz_test.dart`, `1280×760` `comic` képernyőképek (`twoColumn: true`) |
| Mobil görgetés- és overflow-mentes megjelenés | `390×790` és `320×790` képernyőképek (`allFitNoScroll: true`, `overflow320: false`, `ERRORS: NONE`) |
| Teljes repo gate, CI és tesztoldali ellenőrzés | `verify.sh` PASS (880/880), `CI` (`53318928497`) PASS, `CI - DB` (`53318928462`) PASS, `20270102T154624Z-a5f674a` PASS |

## Advisory notes

- Az éles környezet (`tipsterino.hu`) érintetlen maradt (kérésre csak `teszt` kiadás történt).

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-02T16:34:42+01:00 → 2027-01-02T16:39:27+01:00 (285s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/football_quiz_desktop_layout.verify.log`
- git: `main@6ffed27`
- módosított fájlok (git status): 10

**git diff --stat**

```text
 .../presentation/football_quiz_game_screen.dart    | 194 +++++++++++++--------
 .../presentation/football_quiz_poster.dart         | 121 +++++++------
 app/lib/src/shared/widgets/scene.dart              |  43 +++++
 app/test/widget/football_quiz_test.dart            |  42 +++++
 docs/core_logic/football_quiz.md                   |   2 +-
 5 files changed, 277 insertions(+), 125 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/features/football_quiz/presentation/football_quiz_game_screen.dart
 M app/lib/src/features/football_quiz/presentation/football_quiz_poster.dart
 M app/lib/src/shared/widgets/scene.dart
 M app/test/widget/football_quiz_test.dart
 M docs/core_logic/football_quiz.md
?? canvases/football_quiz_desktop_layout.md
?? codex/codex_checklist/football_quiz_desktop_layout.md
?? codex/goals/canvases/fill_canvas_football_quiz_desktop_layout.yaml
?? codex/reports/football_quiz_desktop_layout.md
?? codex/reports/football_quiz_desktop_layout.verify.log
```

<!-- AUTO_VERIFY_END -->
