**PASS**

## Meta

- Task slug: `quick_games_catalog`
- Canvas: `canvases/quick_games_catalog.md`
- Goal: `codex/goals/canvases/fill_canvas_quick_games_catalog.yaml`
- Dátum: 2027-01-02
- Kiadott forrás: `main`, `7ee8620`
- Fókusz: Flutter, routing, lokalizáció, DB beállítás

## Scope

Véletlenszerű kiemelt és három kompakt gyors játék a Játék fülön. A teljes kínálat külön, függőlegesen görgethető oldalon. A játékszabályok módosítása kívül esik ezen a feladaton.

## Változások

- Flutter: `app_router.dart`, `quick_games.dart`, `quick_games_screen.dart`, `play_hub.dart`, `new_game_posters.dart`, `scene_card.dart`, `card_battle_poster.dart`, `football_quiz_poster.dart`, `more_less_poster.dart`, `penalty_poster.dart`.
- Lokalizáció és teszt: `app_en.arb`, `app_hu.arb`, `app_localizations.dart`, `app_localizations_en.dart`, `app_localizations_hu.dart`, `play_hub_test.dart`.
- Adatbázis: `supabase/migrations/20270102091500_quick_games_catalog.sql`.
- Dokumentáció és QA: `docs/core_logic/play_tab.md`, `canvases/quick_games_catalog.md`, `codex/goals/canvases/fill_canvas_quick_games_catalog.yaml`, `codex/codex_checklist/quick_games_catalog.md`, `codex/reports/quick_games_catalog.md`, `codex/reports/quick_games_catalog.verify.log`.

## Verifikáció

- `./scripts/verify.sh --report codex/reports/quick_games_catalog.md` → PASS. Az elemzés tiszta, 876 teszt sikeres.
- `./scripts/flutter.sh test test/widget/play_hub_test.dart --reporter expanded` → 15 teszt átment. A gyors játékok tesztjei ellenőrzik a 320 képpontos előnézetet, a navigációt, a listát és a kapcsolót.
- A kapcsoló migrációját a teszt VPS-en visszagörgetett tranzakcióban ellenőriztem. Az alapérték 0, a kapcsoló támogatja a tesztelői módot.
- `./scripts/vps_release.sh teszt` → `20270102T092321Z-7ee8620`. A tesztoldal `version.json` fájlja `7ee8620` kiadást jelez, a `quick_games_catalog_enabled` tesztoldali értéke 1.
- Chromium, 320 × 790 és 390 × 790, magyar felület. Mind a négy csempe és az Összes játék gomb elfért vízszintes görgetés nélkül. A gomb megnyitotta a katalógust, a visszalépés megtartotta a sorrendet és a görgetés helyét, a Játék fül újranyitásakor más játék került a kiemelésbe. A katalógusból megnyílt a Focikvíz.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-02T10:31:00+01:00 → 2027-01-02T10:35:40+01:00 (280s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/quick_games_catalog.verify.log`
- git: `main@7ee8620`
- módosított fájlok (git status): 4

**git diff --stat**

```text
 app/test/widget/play_hub_test.dart | 10 +---------
 1 file changed, 1 insertion(+), 9 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/test/widget/play_hub_test.dart
?? codex/codex_checklist/quick_games_catalog.md
?? codex/reports/quick_games_catalog.md
?? codex/reports/quick_games_catalog.verify.log
```

<!-- AUTO_VERIFY_END -->

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| Egy kiemelt kártya és három kompakt | `new_game_posters.dart`, `scene_card.dart`, `play_hub_test.dart` |
| Új fülmegnyitásnál sorsolás, visszalépésnél stabil | `play_hub.dart`, `play_hub_test.dart`, tesztoldali Chromium-ellenőrzés |
| Külön függőleges lista és közös játékkínálat | `app_router.dart`, `quick_games_screen.dart`, `quick_games.dart` |
| HU/EN és külön kapcsoló | `app_en.arb`, `app_hu.arb`, `20270102091500_quick_games_catalog.sql` |
| Tesztoldali mobil ellenőrzés | Chromium 320 × 790 és 390 × 790, kiadás `20270102T092321Z-7ee8620` |

## Advisory notes

—
