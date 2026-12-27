**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `team_name_wrap`
* **Kapcsolódó canvas:** `canvases/game/team_name_wrap.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_team_name_wrap.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-sxq19o`
* **Fókusz terület:** App

## 2) Scope
### 2.1 Cél
* Az eredménykártyán a csapatnevek mind a hat kinézetben olvashatók, szó közbeni törés nélkül.

### 2.2 Nem-cél (explicit)
* Más képernyők csapatnevei.

## 3) Változások összefoglalója
* **App:** a `TeamScreen` kártyáján új `_Names` elem, alatta az eredmény.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Mind a hat kinézet képernyőképen átnézve, világos módban, 360 képpont szélesen.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `_MatchHero`, `_Names` | 360 képpont széles kijelzőn egyik kinézet sem tör szót a csapatnévben. | `teams_test.dart` |

## 8) Advisory notes
* Valódi telefonon még nem próbált.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T08:23:07+00:00 → 2026-12-27T08:24:53+00:00 (106s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/team_name_wrap.verify.log`
- git: `claude/project-thread-sxq19o@54099f1`
- módosított fájlok (git status): 8

**git diff --stat**

```text
 .../teams/presentation/screens/team_screen.dart    | 93 +++++++++++++++++-----
 app/test/support/fake_teams_repository.dart        |  3 +-
 app/test/widget/teams_test.dart                    | 61 ++++++++++++++
 3 files changed, 135 insertions(+), 22 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/features/teams/presentation/screens/team_screen.dart
 M app/test/support/fake_teams_repository.dart
 M app/test/widget/teams_test.dart
?? canvases/game/team_name_wrap.md
?? codex/codex_checklist/game/team_name_wrap.md
?? codex/goals/canvases/game/fill_canvas_team_name_wrap.yaml
?? codex/reports/game/team_name_wrap.md
?? codex/reports/game/team_name_wrap.verify.log
```

<!-- AUTO_VERIFY_END -->
