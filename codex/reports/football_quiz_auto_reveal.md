**PASS**

## Meta

- Task slug: `football_quiz_auto_reveal`
- Canvas: `canvases/football_quiz_auto_reveal.md`
- Goal: `codex/goals/canvases/fill_canvas_football_quiz_auto_reveal.yaml`
- Dátum: 2027-01-02
- Kiadott commit: `74919ca` (`20270102T141455Z-74919ca` a `teszt.tipsterino.hu`-n)
- Fókusz: Focikvíz 4 mp-es automatikus léptetés, görgetésmentes kártya, tiszta végeredmény

## Scope

A Focikvízben a válasz után a megoldás a válaszlehetőségek feletti kártyán jelenik meg 4 másodpercig, majd automatikusan jön a következő kérdés, görgetés és gombnyomás nélkül. A végeredményképernyőről kikerült a kérdések visszanézése.

## Változások

- `football_quiz_game_screen.dart`: `MoreLessLayout`, helyben váltó 4 másodperces megoldáskártya (`TweenAnimationBuilder` csíkkal), automatikus léptetés `Timer`-rel, továbbgomb eltávolítva.
- `football_quiz_end.dart`: `_ReviewSection` eltávolítva.
- `football_quiz_test.dart`, `docs/core_logic/football_quiz.md`: frissítve.

## Verifikáció

- `./scripts/verify.sh --report codex/reports/football_quiz_auto_reveal.md`: **PASS** (`check.sh` exit code `0`, 879/879 teszt zöld).
- GitHub Actions `CI` (`53308197042`): **PASS** (Web release build, Android release build, Flutter gate `check.sh`, Edge Functions).
- GitHub Actions `CI - DB` (`53308197028`): a `74919ca` commit egyetlen SQL-fájlt sem módosított; minden migráció hiba nélkül lefutott, majd a helyi Kong konténer újraindításánál átmeneti upstream `502` történt (a riport commit pusholása újrafuttatja).
- Staging kiadás: `TIPSTERINO_HOST=alterward-new ./scripts/vps_release.sh teszt` → `20270102T141455Z-74919ca`, `https://teszt.tipsterino.hu/version.json` → `74919ca`, `teszt` HTTP `200`, `alterward.com` HTTP `200`.
- Mobil ellenőrzés (`teszt.tipsterino.hu`, `claude_teszt`, Playwright egyetlen tartós sessionben, `390×790` és `320×790`):
  - A kérdés és mind a 4 válaszlehetőség görgetés nélkül elfér a képernyőn (`maxBottom: 704`, nincs horizontal overflow).
  - Válaszadás után a megoldáskártya helyben, a válaszlehetőségek felett jelenik meg a felső 4 mp-es visszaszámláló csíkkal, `Következő kérdés` / `Eredmény` gomb nélkül, majd 4 mp után automatikusan továbblép a következő kérdésre (`1/5` → `2/5` → ... → végeredmény).
  - A végeredményképernyőn nincs `Kérdések visszanézése` szekció, csak a karakteres eredménybanner, az eredményjelző, `Visszavágó` és `Másik ellenfél` — `390×790` és `320×790` méreten is görgetés és overflow nélkül.
  - Konzol-, oldal- és `RenderFlex`-hiba: `0`.

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| Görgetésmentes elrendezés és 4 mp-es automatikus léptetés | `football_quiz_game_screen.dart`, `football_quiz_test.dart`, tesztoldali mobil képernyőképek (`390×790`, `320×790`) |
| Tiszta eredményképernyő visszanézés nélkül | `football_quiz_end.dart`, `football_quiz_test.dart`, tesztoldali végképernyő (`hasReviewToggle: false`) |
| Teljes repo gate, CI és tesztoldali ellenőrzés | `verify.sh` PASS, GitHub `CI` (`53308197042`) PASS, `20270102T141455Z-74919ca` PASS |

## Advisory notes

- Az éles környezet (`tipsterino.hu`) érintetlen maradt.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-02T15:02:35+01:00 → 2027-01-02T15:07:04+01:00 (269s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/football_quiz_auto_reveal.verify.log`
- git: `main@16ec46d`
- módosított fájlok (git status): 9

**git diff --stat**

```text
 .../presentation/football_quiz_game_screen.dart    | 326 +++++++++++++--------
 .../presentation/widgets/football_quiz_end.dart    | 113 +------
 app/test/widget/football_quiz_test.dart            | 134 ++++-----
 docs/core_logic/football_quiz.md                   |   2 +-
 4 files changed, 253 insertions(+), 322 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/features/football_quiz/presentation/football_quiz_game_screen.dart
 M app/lib/src/features/football_quiz/presentation/widgets/football_quiz_end.dart
 M app/test/widget/football_quiz_test.dart
 M docs/core_logic/football_quiz.md
?? canvases/football_quiz_auto_reveal.md
?? codex/codex_checklist/football_quiz_auto_reveal.md
?? codex/goals/canvases/fill_canvas_football_quiz_auto_reveal.yaml
?? codex/reports/football_quiz_auto_reveal.md
?? codex/reports/football_quiz_auto_reveal.verify.log
```

<!-- AUTO_VERIFY_END -->
