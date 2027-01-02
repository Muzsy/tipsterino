# WebP CPU-only javítás + mintás oldalsáv + egyoszlopos Focikvíz – ellenőrzőlista

## Dry Run

- [x] `flutter_bootstrap.js` CPU-only (`!hasWebGL`) `MakeLazyImageFromTextureSource` → 2D canvas + `ck.MakeImage` fallback beépítve.
- [x] `AppShell` `NavigationRail` `SceneGround`-ba téve (`ClipRect`-tel), így minden kinézet saját mintáját kapja.
- [x] Focikvíz visszaállítva egyoszlopos, letisztult kártyára.

## DoD

- [x] `--disable-webgl` (CPU-only, `webGLVersion is -1`) Chrome-ban megjelenik minden `.webp` minta és figura (`Focikvíz`, `Több vagy kevesebb?`, `Focikártya-csata`, oldalsáv).
- [x] Az asztali oldalsáv minden kinézetben (pl. `comic`, `stickers`, `arcade`) az adott kinézet mintáját mutatja.
- [x] A Focikvíz asztalon és mobilon is egyoszlopos, görgetés- és overflow-mentes.
- [x] Teljes repo gate (`verify.sh`), GitHub CI és tesztoldali ellenőrzés átment.
