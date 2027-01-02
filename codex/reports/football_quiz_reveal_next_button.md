**PASS**

## Meta

- Task slug: `football_quiz_reveal_next_button`
- Canvas: `canvases/football_quiz_reveal_next_button.md`
- Goal: `codex/goals/canvases/fill_canvas_football_quiz_reveal_next_button.yaml`
- Dátum: 2027-01-02
- Kiadott commit: `0e0c965` (`20270102T144222Z-0e0c965` a `teszt.tipsterino.hu`-n)
- Fókusz: Focikvíz megoldáskártya jobb alsó Következő gomb, automata léptetés eltávolítása

## Scope

A Focikvíz megoldáskártyájából kikerült a 4 másodperces időzített automatikus továbblépés és a visszaszámláló csík, helyette a kártya jobb alsó sarkában egy kompakt `Következő` (az utolsó kérdésnél `Eredmény`) gombbal léphet tovább a játékos, görgetés nélkül.

## Változások

- `football_quiz_game_screen.dart`: `_revealTimer`, `revealDuration` és `TweenAnimationBuilder` eltávolítva; a `_solutionCard` jobb alsó sarkába kompakt `FilledButton.icon` (`Következő` / `Eredmény`) került.
- `app_hu.arb`, `app_en.arb` + generált `app_localizations*.dart`: `football_quiz_next_question` → `Következő` / `Next`.
- `football_quiz_test.dart`, `docs/core_logic/football_quiz.md`: frissítve.

## Verifikáció

- `./scripts/flutter.sh gen-l10n` + `./scripts/flutter.sh analyze` (0 hiba) + `./scripts/flutter.sh test test/widget/football_quiz_test.dart` (5/5 zöld).
- `./scripts/verify.sh --report codex/reports/football_quiz_reveal_next_button.md`: **PASS** (`check.sh` exit code `0`, 879/879 teszt zöld).
- GitHub Actions `CI` (`53311410313`): **PASS**; `CI - DB` (`53311410036`): **PASS**.
- Staging kiadás: `TIPSTERINO_HOST=alterward-new ./scripts/vps_release.sh teszt` → `20270102T144222Z-0e0c965`, `https://teszt.tipsterino.hu/version.json` → `0e0c965`, `teszt` HTTP `200`, `alterward.com` HTTP `200`.
- Mobil ellenőrzés (`teszt.tipsterino.hu`, `teszt_panda`, Playwright egyetlen tartós sessionben, `390×790` és `320×790`):
  - A megoldáskártya jobb alsó sarkában megjelenik a `Következő →` gomb (`390×790`: `left=210, right=362, bottom=498 <= firstOptTop=520`), a záró kérdésnél `Eredmény →`, visszaszámláló csík nélkül.
  - 5 másodperc várakozás után sem lép tovább automatikusan (`stillOnQ1: true, nextStillVisible: true`), a gombra kattintva azonnal vált a következő kérdésre.
  - `390×790` és `320×790` méreten is minden elem görgetés és horizontal overflow nélkül elfér; konzol-/layout-hiba: `0`.

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| Manuális léptetés jobb alsó gombbal, automata időzítő nélkül | `football_quiz_game_screen.dart`, `football_quiz_test.dart`, tesztoldali 5 mp-es várakozás teszt (`stillOnQ1: true`) |
| Görgetés- és overflow-mentes mobil megjelenés | `390×790` és `320×790` képernyőképek (`allOptionsFitNoScroll: true`, `overflowQ2_320: false`, `ERRORS: NONE`) |
| Teljes repo gate, CI és tesztoldali ellenőrzés | `verify.sh` PASS, `CI` (`53311410313`) PASS, `CI - DB` (`53311410036`) PASS, `20270102T144222Z-0e0c965` PASS |

## Advisory notes

- Az éles környezet (`tipsterino.hu`) érintetlen maradt.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-02T15:30:13+01:00 → 2027-01-02T15:34:47+01:00 (274s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/football_quiz_reveal_next_button.verify.log`
- git: `main@a078f21`
- módosított fájlok (git status): 13

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  2 +-
 app/lib/l10n/app_hu.arb                            |  2 +-
 app/lib/l10n/app_localizations.dart                |  2 +-
 app/lib/l10n/app_localizations_en.dart             |  2 +-
 app/lib/l10n/app_localizations_hu.dart             |  2 +-
 .../presentation/football_quiz_game_screen.dart    | 69 +++++++++++-----------
 app/test/widget/football_quiz_test.dart            | 28 ++++++---
 docs/core_logic/football_quiz.md                   |  2 +-
 8 files changed, 63 insertions(+), 46 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/features/football_quiz/presentation/football_quiz_game_screen.dart
 M app/test/widget/football_quiz_test.dart
 M docs/core_logic/football_quiz.md
?? canvases/football_quiz_reveal_next_button.md
?? codex/codex_checklist/football_quiz_reveal_next_button.md
?? codex/goals/canvases/fill_canvas_football_quiz_reveal_next_button.yaml
?? codex/reports/football_quiz_reveal_next_button.md
?? codex/reports/football_quiz_reveal_next_button.verify.log
```

<!-- AUTO_VERIFY_END -->
