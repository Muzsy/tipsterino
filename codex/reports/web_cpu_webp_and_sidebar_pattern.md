**PASS**

## Meta

- Task slug: `web_cpu_webp_and_sidebar_pattern`
- Canvas: `canvases/web_cpu_webp_and_sidebar_pattern.md`
- Goal: `codex/goals/canvases/fill_canvas_web_cpu_webp_and_sidebar_pattern.yaml`
- Dátum: 2027-01-02
- Kiadott commit: `eb97d65` (`20270102T164654Z-eb97d65` a `teszt.tipsterino.hu`-n)
- Fókusz: CPU-only Chrome WebP javítás, kinézet-mintás oldalsáv, Focikvíz egyoszlopos visszaállítás

## Scope

CPU-only Chrome (`webGLVersion is -1`) alatt a CanvasKit `MakeLazyImageFromTextureSource` csak GPU `makeTexture()`-t implementált, így az összes nem-animált `.webp`/`.png` kép üres maradt. A `flutter_bootstrap.js`-ben `!hasWebGL` esetén 2D `<canvas>` → `ck.MakeImage(...)` fallbacket kapott (WebGL-es böngészőkben változatlan marad). Az asztali oldalsáv (`NavigationRail`) minden kinézetben megkapta az adott kinézet mintáját (`SceneGround` + `ClipRect`), a Focikvíz pedig visszatért a letisztult egyoszlopos elrendezésre.

## Változások

- `app/web/flutter_bootstrap.js`: CPU-only (`!hasWebGL`) `MakeLazyImageFromTextureSource` → 2D canvas + `ck.MakeImage(...)` fallback.
- `app/lib/src/shared/widgets/scene.dart`, `app/lib/src/app/router/app_shell.dart`: `ClipRect` + `SceneGround` az oldalsáv mögé minden kinézetben.
- `football_quiz_game_screen.dart`, `football_quiz_poster.dart`, `football_quiz_test.dart`, `docs/core_logic/football_quiz.md`: Focikvíz visszaállítva egyoszlopos elrendezésre.

## Verifikáció

- `./scripts/verify.sh --report codex/reports/web_cpu_webp_and_sidebar_pattern.md`: **PASS** (`check.sh` exit code `0`, 880/880 teszt zöld).
- GitHub Actions `CI` (`53326154833`): **PASS**; `CI - DB` (`53326154866`): **PASS**.
- Staging kiadás: `TIPSTERINO_HOST=alterward-new ./scripts/vps_release.sh teszt` → `20270102T164654Z-eb97d65`, `https://teszt.tipsterino.hu/version.json` → `eb97d65`, `teszt` HTTP `200`, `alterward.com` HTTP `200`.
- `--disable-webgl --disable-webgl2` (CPU-only Chrome, `webGLVersion is -1`) ellenőrzés a `teszt.tipsterino.hu`-n (`teszt_beka`, Playwright egyetlen tartós sessionben):
  - `comic` oldalsáv (`182` szín), Focikvíz poszter (`156` szín), Focikvíz lila kérdéskártya (`75` szín, egyoszlopos `isSingleColumn: true`), `Több vagy kevesebb?` kék poszter + robot figura (`111` szín) mind hibátlanul megjelentek CPU-only módban.
  - `stickers` (`58` szín, sárga napsugarak) és `arcade` (`268` szín, neon-rács + pixelek) oldalsávok szintén tökéletesen jelennek meg.
  - Konzol-/layout-hiba: `0` (`ERRORS: NONE`).

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| CPU-only Chrome (`webGLVersion == -1`) `.webp` javítás | `flutter_bootstrap.js`, `--disable-webgl` teszt képernyőképek (`unique_colors`: 1 → 75–268) |
| Kinézet-mintás oldalsáv minden témában | `app_shell.dart`, `scene.dart`, `comic`/`stickers`/`arcade` oldalsáv képernyőképek |
| Focikvíz egyoszlopos elrendezés asztalon és mobilon | `football_quiz_game_screen.dart`, `football_quiz_test.dart`, `isSingleColumn: true` |
| Teljes repo gate, CI és tesztoldali ellenőrzés | `verify.sh` PASS (880/880), `CI` (`53326154833`) PASS, `CI - DB` (`53326154866`) PASS, `20270102T164654Z-eb97d65` PASS |

## Advisory notes

- Az éles környezet (`tipsterino.hu`) érintetlen maradt (kérésre csak `teszt` kiadás történt).

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-02T17:15:26+01:00 → 2027-01-02T17:20:29+01:00 (303s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/web_cpu_webp_and_sidebar_pattern.verify.log`
- git: `main@39da754`
- módosított fájlok (git status): 13

**git diff --stat**

```text
 app/lib/src/app/router/app_shell.dart              |  43 +++--
 .../presentation/football_quiz_game_screen.dart    | 193 ++++++++-------------
 .../presentation/football_quiz_poster.dart         | 121 ++++++-------
 app/lib/src/shared/widgets/scene.dart              |  38 ++--
 app/test/widget/football_quiz_test.dart            |   9 +-
 app/web/flutter_bootstrap.js                       |   7 +-
 docs/core_logic/football_quiz.md                   |   2 +-
 scripts/build_web.sh                               |   3 +
 8 files changed, 182 insertions(+), 234 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/app/router/app_shell.dart
 M app/lib/src/features/football_quiz/presentation/football_quiz_game_screen.dart
 M app/lib/src/features/football_quiz/presentation/football_quiz_poster.dart
 M app/lib/src/shared/widgets/scene.dart
 M app/test/widget/football_quiz_test.dart
 M app/web/flutter_bootstrap.js
 M docs/core_logic/football_quiz.md
 M scripts/build_web.sh
?? canvases/web_cpu_webp_and_sidebar_pattern.md
?? codex/codex_checklist/web_cpu_webp_and_sidebar_pattern.md
?? codex/goals/canvases/fill_canvas_web_cpu_webp_and_sidebar_pattern.yaml
?? codex/reports/web_cpu_webp_and_sidebar_pattern.md
?? codex/reports/web_cpu_webp_and_sidebar_pattern.verify.log
```

<!-- AUTO_VERIFY_END -->
