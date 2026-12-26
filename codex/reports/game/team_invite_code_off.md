**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `team_invite_code_off`
* **Kapcsolódó canvas:** `canvases/game/team_invite_code_off.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_team_invite_code_off.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-sxq19o`
* **Fókusz terület:** App

## 2) Scope
### 2.1 Cél
* Kikapcsolt csapatoknál az app egyetlen csapatfüggvényt se hívjon a szerveren.

### 2.2 Nem-cél (explicit)
* Szerveroldali változás, új képernyő.

## 3) Változások összefoglalója
* **App:** a `teamInviteCodeProvider` is a kapcsolót figyelő `_enabledRepository()`-t használja.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A javítás nélkül az új ellenőrzés elbukik.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `teamInviteCodeProvider` | Kikapcsolva a meghívó oldala nem kér kódot. | `teams_test.dart` |

## 8) Advisory notes
* Valódi szerveren még nem próbált.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T23:47:50+00:00 → 2026-12-26T23:49:34+00:00 (104s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/team_invite_code_off.verify.log`
- git: `claude/project-thread-sxq19o@90267d8`
- módosított fájlok (git status): 8

**git diff --stat**

```text
 .../teams/presentation/state/teams_providers.dart     |  6 +++---
 app/test/support/fake_teams_repository.dart           |  7 ++++++-
 app/test/widget/teams_test.dart                       | 19 +++++++++++++++----
 3 files changed, 24 insertions(+), 8 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/features/teams/presentation/state/teams_providers.dart
 M app/test/support/fake_teams_repository.dart
 M app/test/widget/teams_test.dart
?? canvases/game/team_invite_code_off.md
?? codex/codex_checklist/game/team_invite_code_off.md
?? codex/goals/canvases/game/fill_canvas_team_invite_code_off.yaml
?? codex/reports/game/team_invite_code_off.md
?? codex/reports/game/team_invite_code_off.verify.log
```

<!-- AUTO_VERIFY_END -->
