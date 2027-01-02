**PASS**

## Meta

- Task slug: `quick_game_opponents`
- Canvas: `canvases/quick_game_opponents.md`
- Goal: `codex/goals/canvases/fill_canvas_quick_game_opponents.yaml`
- Dátum: 2027-01-02
- Kiadott forrás: `main`, `3b12036`
- Fókusz: Flutter, gyors játékok kezdőképernyője

## Scope

A négy gyors játék kezdőképernyőjén közös a barátválasztás, a gép elleni lehetőség megjelenítése és az indítás elrendezése. A meglévő kezdőképernyők adják át az engedélyezett lehetőségeket és az indítás műveletét.

## Változások

- Közös kezdőképernyő-elrendezés és ellenfélválasztó a `quick_game_opponents.dart` fájlban. A rács a Több vagy kevesebb? korábbi barátkártyáját használja.
- Integráció a `football_quiz_screen.dart`, `more_less_screen.dart`, `card_battle_screen.dart` és `penalty_opponents_screen.dart` fájlokban.
- Ellenőrzés és dokumentáció a `football_quiz_test.dart`, `penalty_test.dart`, `docs/core_logic/play_tab.md` fájlokban, továbbá a canvasban, goalban, checklistben és riportban.

## Verifikáció

- `./scripts/verify.sh --report codex/reports/quick_game_opponents.md` → PASS (`check.sh` exit kód `0`).
- GitHub CI a `3b12036` commiton: `CI` és `CI - DB` (mind az 5 job) zöld.
- `./scripts/vps_release.sh teszt` → `20270102T113522Z-3b12036`. A `teszt.tipsterino.hu/version.json` `3b12036` kiadást jelez, a `teszt` és az `alterward` is `200 OK`.
- Chromium (`claude_teszt` tesztfiók, magyar felület, `390 × 790` és `320 × 790`): mind a négy gyors játék (`/football-quiz`, `/more-less`, `/card-battle`, `/penalty`) hiba és vízszintes túlcsordulás nélkül jelenik meg. A Focikvízen és a Több vagy kevesebb? oldalon a többes kijelölés (`teszt_bagoly` + `teszt_panda` → `Játék 2 baráttal`), a Focikártya-csatán és a Tizenegyespárbajon az egyes kijelölés (`Kihívom`, illetve `Elküldöm`) és a jelenlétjelzés rendben működik; a gépkártya a három azt támogató játékon látszik, a Focikvízen nem; a Tizenegyespárbaj indítása megnyitja a `/penalty/send/:friendId` oldalt.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-02T11:11:40+01:00 → 2027-01-02T11:15:32+01:00 (232s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/quick_game_opponents.verify.log`
- git: `main@3b12036`
- módosított fájlok (git status): 3

**git status --porcelain (preview)**

```text
?? codex/codex_checklist/quick_game_opponents.md
?? codex/reports/quick_game_opponents.md
?? codex/reports/quick_game_opponents.verify.log
```

<!-- AUTO_VERIFY_END -->

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| Négy közös képernyő és egységes barátrács | `quick_game_opponents.dart` és a négy játék kezdőképernyője |
| Eredeti ellenfélkorlát, kapcsolódó módok és útvonalak | A meglévő játékindító függvények, a widgettesztek és a tesztoldali Chromium-ellenőrzés |
| Tesztoldali ellenőrzés | `20270102T113522Z-3b12036`, Chromium `390 × 790` és `320 × 790`, 4/4 gyors játék, 0 hiba |

## Advisory notes

—
