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
* **App:** az `AuthNotifier` minden belépésnél átadja a tokent a Realtime-nak.
* **App:** `watchUserRows()` pótolja az elveszett feliratkozást, és kérésre rendszeresen lekérdez.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A teszt helyi WebSocket-kiszolgálóval utánozza a Realtime-ot; a régi kóddal három eset megbukott, az újjal mind a négy átmegy.
* A `realtime_token_test.dart` a régi kóddal megbukott, az újjal átmegy.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `AuthNotifier._handleAuthenticated()` | Jelszó-visszaállító linkkel való belépés után is működik az élő kapcsolat. | `realtime_token_test.dart` |
| #2 | PASS | `watchUserRows()` | Lezárt vagy elutasított feliratkozás helyett új nyílik. | `live_query_test.dart` |
| #3 | PASS | `SupabaseTeamChatRepository.watchLatest()` | A nyitott csapatchat jelzés nélkül is frissül. | `live_query_test.dart` |

## 8) Advisory notes
* A próbaoldalon látott esetet a naplók alapján a jelszó-visszaállításos belépés okozta; valódi szerverrel a javítás még nem próbált.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-29T09:09:49+00:00 → 2026-12-29T09:12:22+00:00 (153s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/team_chat_live_refresh.verify.log`
- git: `claude/project-thread-sxq19o@0e267bf`
- módosított fájlok (git status): 8

**git diff --stat**

```text
 .../auth/presentation/state/auth_provider.dart     |   4 +
 canvases/game/team_chat_live_refresh.md            |   8 +-
 .../codex_checklist/game/team_chat_live_refresh.md |   5 +-
 .../game/fill_canvas_team_chat_live_refresh.yaml   |   7 +-
 codex/reports/game/team_chat_live_refresh.md       |  43 +-
 .../reports/game/team_chat_live_refresh.verify.log | 992 +++++++++++----------
 docs/core_logic/notifications.md                   |   2 +-
 7 files changed, 520 insertions(+), 541 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/features/auth/presentation/state/auth_provider.dart
 M canvases/game/team_chat_live_refresh.md
 M codex/codex_checklist/game/team_chat_live_refresh.md
 M codex/goals/canvases/game/fill_canvas_team_chat_live_refresh.yaml
 M codex/reports/game/team_chat_live_refresh.md
 M codex/reports/game/team_chat_live_refresh.verify.log
 M docs/core_logic/notifications.md
?? app/test/unit/realtime_token_test.dart
```

<!-- AUTO_VERIFY_END -->
