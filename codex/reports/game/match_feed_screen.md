**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `match_feed_screen`
* **Kapcsolódó canvas:** `canvases/game/match_feed_screen.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_match_feed_screen.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/jatek-meccskartyak-kepernyo`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* Az app főoldalán és egy külön oldalon meccsenként egy kártya mutatja a barátok tippjeit, a kezdéstől felfordítva.

### 2.2 Nem-cél (explicit)
* A jogi szövegek módosítása (Ákos jóváhagyására vár), a funkció bekapcsolása, hozzászólás, élő eredmény.

## 3) Változások összefoglalója
* Főoldali blokk legfeljebb három kártyával, és az összes kártya oldala (`/friends-tips`).
* Kezdés előtt csak a tippelő barátok száma látszik, a kezdéskor a kártyák újratöltődnek.
* Kezdés után mindenki a tippje oszlopában, a helyes oszlop jelölve, alatta rövid összegzés; barát nélkül százalékos megoszlás.
* Barátra koppintva négy reakció vagy csevegés.
* Kapcsoló a beállításokban, és állandó tájékoztató sor az összes kártya oldalán.
* `feed_enabled` = 0 mellett semmi nem látszik belőle.
* A szabályok: `docs/core_logic/match_feed.md`.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az összes kártya oldala és a reakciós lap képe mindkét kinézetben, 390 képpont szélesen átnézve.
* Valódi Supabase-zel nem próbált; a válasz szerkezete a migrációból való.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Kikapcsolva semmi nem látszik | PASS | `match_feed_block.dart` | `match_feed_test.dart` |
| #2 Főoldali blokk és összes kártya | PASS | `match_feed_block.dart`, `match_feed_screen.dart` | `match_feed_test.dart` |
| #3 Rejtett tippek és felfordulás a kezdéskor | PASS | `feed_card_view.dart`, `feed_card_list.dart` | `match_feed_test.dart` |
| #4 Összegzés és megoszlás | PASS | `feed_card_view.dart`, `outcome_column.dart` | `match_feed_test.dart` |
| #5 Reakció és visszavonás | PASS | `reaction_sheet.dart` | `match_feed_test.dart` |
| #6 Meghívó barát nélkül | PASS | `feed_invite_card.dart` | `match_feed_test.dart` |
| #7 Láthatóság kapcsolója | PASS | `settings_screen.dart` | `match_feed_test.dart` |
| #8 Esemény a reakciókról | PASS | `events_inbox_screen.dart` | `events_inbox_filter_test.dart` |

## 6) Lokalizáció
Új kulcsok magyarul és angolul: `feed_*`, `settings_tips_shared*`, `event_reactions_*`.

## 8) Advisory notes
* A bekapcsolás előtt az adatkezelési tájékoztatót módosítani kell.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T23:21:56+00:00 → 2026-12-26T23:23:39+00:00 (103s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/match_feed_screen.verify.log`
- git: `claude/jatek-meccskartyak-kepernyo@df5ad5a`
- módosított fájlok (git status): 4

**git diff --stat**

```text
 .../presentation/screens/match_feed_screen.dart    |  23 +-
 app/test/widget/match_feed_test.dart               |   7 +
 codex/reports/game/match_feed_screen.verify.log    | 452 +++++++++++----------
 docs/core_logic/match_feed.md                      |   2 +-
 4 files changed, 260 insertions(+), 224 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/features/match_feed/presentation/screens/match_feed_screen.dart
 M app/test/widget/match_feed_test.dart
 M codex/reports/game/match_feed_screen.verify.log
 M docs/core_logic/match_feed.md
```

<!-- AUTO_VERIFY_END -->
