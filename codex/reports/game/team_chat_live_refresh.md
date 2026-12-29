**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `team_chat_live_refresh`
* **Kapcsolódó canvas:** `canvases/game/team_chat_live_refresh.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_team_chat_live_refresh.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-sxq19o`
* **Fókusz terület:** App

## 2) Scope
### 2.1 Cél
* Mások új üzenetei újratöltés nélkül megjelennek a nyitott csapatchatben, akkor is, ha az élő kapcsolat megszakadt.

### 2.2 Nem-cél (explicit)
* A baráti beszélgetés lekérdezése, szerverbeállítások.

## 3) Változások összefoglalója
* **App:** `watchUserRows()` pótolja az elveszett feliratkozást, és kérésre rendszeresen lekérdez.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A teszt helyi WebSocket-kiszolgálóval utánozza a Realtime-ot; a régi kóddal három eset megbukott, az újjal mind a négy átmegy.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `watchUserRows()` | Lezárt vagy elutasított feliratkozás helyett új nyílik. | `live_query_test.dart` |
| #2 | PASS | `SupabaseTeamChatRepository.watchLatest()` | A nyitott csapatchat jelzés nélkül is frissül. | `live_query_test.dart` |

## 8) Advisory notes
* A próbaoldalon látott leállás oka nincs bizonyítva.
* Valódi Supabase-zel még nem próbált.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-29T09:04:53+00:00 → 2026-12-29T09:07:31+00:00 (158s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/team_chat_live_refresh.verify.log`
- git: `claude/project-thread-sxq19o@9faa04e`
- módosított fájlok (git status): 9

**git diff --stat**

```text
 app/lib/src/core/clients/live_query.dart           | 74 ++++++++++++++++------
 .../features/teams/data/team_chat_repository.dart  | 25 +++++---
 docs/core_logic/notifications.md                   |  2 +-
 3 files changed, 71 insertions(+), 30 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/core/clients/live_query.dart
 M app/lib/src/features/teams/data/team_chat_repository.dart
 M docs/core_logic/notifications.md
?? app/test/unit/live_query_test.dart
?? canvases/game/team_chat_live_refresh.md
?? codex/codex_checklist/game/team_chat_live_refresh.md
?? codex/goals/canvases/game/fill_canvas_team_chat_live_refresh.yaml
?? codex/reports/game/team_chat_live_refresh.md
?? codex/reports/game/team_chat_live_refresh.verify.log
```

<!-- AUTO_VERIFY_END -->
