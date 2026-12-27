**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `team_live_members`
* **Kapcsolódó canvas:** `canvases/game/team_live_members.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_team_live_members.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-sxq19o`
* **Fókusz terület:** App

## 2) Scope
### 2.1 Cél
* Ha valaki belép a csapatba vagy kilép, a többi tag nyitott appjában is frissül a csapat.

### 2.2 Nem-cél (explicit)
* Szerveroldali változás.

## 3) Változások összefoglalója
* **App:** az `unreadTeamMessagesProvider` minden jelzésre frissíti a `teamProvider`-t és a `teamMatchProvider`-t.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A javítás nélkül az új teszt elbukik.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `unreadTeamMessagesProvider` | Az új tag a nyitott Tagok oldalon megjelenik, felugró jelzés nélkül. | `teams_test.dart` |

## 8) Advisory notes
* Valódi Realtime-mal még nem próbált.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-27T07:50:06+00:00 → 2026-12-27T07:51:56+00:00 (110s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/team_live_members.verify.log`
- git: `claude/project-thread-sxq19o@d9194a3`
- módosított fájlok (git status): 9

**git diff --stat**

```text
 .../teams/presentation/state/teams_providers.dart         | 15 ++++++++++++++-
 app/test/support/fake_teams_repository.dart               | 12 +++++++++++-
 app/test/widget/teams_test.dart                           | 15 +++++++++++++++
 docs/core_logic/teams.md                                  |  2 +-
 4 files changed, 41 insertions(+), 3 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/features/teams/presentation/state/teams_providers.dart
 M app/test/support/fake_teams_repository.dart
 M app/test/widget/teams_test.dart
 M docs/core_logic/teams.md
?? canvases/game/team_live_members.md
?? codex/codex_checklist/game/team_live_members.md
?? codex/goals/canvases/game/fill_canvas_team_live_members.yaml
?? codex/reports/game/team_live_members.md
?? codex/reports/game/team_live_members.verify.log
```

<!-- AUTO_VERIFY_END -->
