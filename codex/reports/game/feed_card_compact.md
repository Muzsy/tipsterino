**PASS**

## 1) Meta
* **Task slug:** `feed_card_compact`
* **Kapcsolódó canvas:** `canvases/game/feed_card_compact.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_feed_card_compact.yaml`
* **Futás dátuma:** 2026-12-27
* **Branch / commit:** `claude/project-thread-03iuss`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* Ne legyenek magas, üres odds-dobozok a meccskártyán.

### 2.2 Nem-cél (explicit)
* A kezdés előtti, lefordított kártyák.

## 3) Változások összefoglalója
* **UI:** egysoros oddsok, alattuk a tippelők kimenetelenként.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `outcome_tippers.dart` | `match_feed_test.dart` |
| #2 | PASS | `outcome_tippers.dart` | `match_feed_test.dart` |
| #3 | PASS | `outcome_tippers.dart` | képernyőképek |

## 6) Lokalizáció
Új kulcs: `feed_more_people` (HU, EN).

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T21:28:24+00:00 → 2026-12-27T21:30:41+00:00 (137s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/feed_card_compact.verify.log`
- git: `claude/project-thread-03iuss@7592543`
- módosított fájlok (git status): 14

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |   2 +
 app/lib/l10n/app_hu.arb                            |   2 +
 app/lib/l10n/app_localizations.dart                |   6 +
 app/lib/l10n/app_localizations_en.dart             |   5 +
 app/lib/l10n/app_localizations_hu.dart             |   5 +
 .../presentation/widgets/feed_card_view.dart       |  30 +--
 .../presentation/widgets/outcome_tippers.dart      | 232 ++++++++++++++-------
 app/test/widget/match_feed_test.dart               |  29 +++
 docs/core_logic/match_feed.md                      |   1 +
 9 files changed, 221 insertions(+), 91 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/features/match_feed/presentation/widgets/feed_card_view.dart
RM app/lib/src/features/match_feed/presentation/widgets/outcome_column.dart -> app/lib/src/features/match_feed/presentation/widgets/outcome_tippers.dart
 M app/test/widget/match_feed_test.dart
 M docs/core_logic/match_feed.md
?? canvases/game/feed_card_compact.md
?? codex/codex_checklist/game/feed_card_compact.md
?? codex/goals/canvases/game/fill_canvas_feed_card_compact.yaml
?? codex/reports/game/feed_card_compact.md
?? codex/reports/game/feed_card_compact.verify.log
```

<!-- AUTO_VERIFY_END -->
