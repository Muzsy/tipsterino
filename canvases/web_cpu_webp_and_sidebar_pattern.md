# WebP képek CPU-only Chrome javítása, oldalsáv minta minden kinézetben, Focikvíz egyoszlopos visszaállítás

## Cél

1. Asztali Chrome-ban `webGLVersion == -1` (CPU-only fallback) esetén is jelenjen meg minden `.webp` kép (`pattern.webp`, `scene.webp`, figurák, öltöző stb.).
2. Az asztali oldalsáv (`NavigationRail`) minden kinézetben kapja meg a kinézetre jellemző `pattern.webp` mintát.
3. A Focikvíz térjen vissza a letisztult, egyoszlopos elrendezéshez (grafika nélkül a kérdéskártyán).

## Követelmények

- `app/web/flutter_bootstrap.js`: ha a böngészőben nincs WebGL (`webGLVersion == -1`, CPU-only CanvasKit), a `MakeLazyImageFromTextureSource` 2D `<canvas>` + `ck.MakeImage(...)` segítségével olvassa be a pixeleket (a gyári GPU-only `makeTexture()` helyett, amely CPU-only surface-en üresen hagyta az összes `.webp`/`.png` képet). WebGL-es böngészőkben változatlan marad a működés.
- `app/lib/src/shared/widgets/scene.dart`: `SceneGround` `ClipRect`-tel vágja le a `BoxFit.cover` mintát.
- `app/lib/src/app/router/app_shell.dart`: a `NavigationRail` `SceneGround(colors: (ground: palette.bar, text: palette.onBar))` hátteret kap `backgroundColor: Colors.transparent` beállítással, így mind a 6 kinézetben (világos és sötét módban is) megjelenik az adott kinézet mintája.
- `football_quiz_game_screen.dart` & `football_quiz_poster.dart`: kétoszlopos elrendezés és a kérdéskártyára tett extra grafika visszavonva; marad az egyoszlopos `MoreLessLayout` teljes szélességű eredményjelzővel.
- Tesztek (`verify.sh`), staging (`teszt.tipsterino.hu`) kiadás és `--disable-webgl` (CPU-only Chrome) + normál desktop/mobil ellenőrzés.
