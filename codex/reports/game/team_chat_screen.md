**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `team_chat_screen`
* **Kapcsolódó canvas:** `canvases/game/team_chat_screen.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_team_chat_screen.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-sxq19o`
* **Fókusz terület:** App

## 2) Scope
### 2.1 Cél
* A csapat tagjai az appban írhatnak egymásnak, és ott látják a csapatmeccs híreit.

### 2.2 Nem-cél (explicit)
* Push értesítés, képküldés, jogi szövegek.

## 3) Változások összefoglalója
* **App:** `/team/chat` útvonal, `TeamChatRepository`, jelzések; közös `MessageInputBar`.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Képernyőképek telefonméretben, magyarul, Matricás kinézetben átnézve.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 | PASS | `TeamChatScreen` | Az üzenetek, a törölt üzenet helye és a csapathírek olvashatók, a régebbiek görgetésre betöltődnek. | `teams_test.dart` |
| #2 | PASS | `TeamChatScreen._send` | Az el nem küldött üzenet a mezőben marad, és látszik az oka. | `teams_test.dart` |
| #3 | PASS | `TeamChatScreen._openMenu` | Üzenetet a kapitány törölhet, bárki jelenthet. | `teams_test.dart` |
| #4 | PASS | `unreadTeamMessagesProvider`, `NoticeHost` | Az olvasatlan üzenet számmal és felugró jelzéssel látszik, a megnyitott chatben nem. | `teams_test.dart` |

## 8) Advisory notes
* Az élő frissítés valódi Supabase-zel és telefonon még nem próbált.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T23:24:50+00:00 → 2026-12-26T23:26:22+00:00 (92s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/team_chat_screen.verify.log`
- git: `claude/project-thread-sxq19o@385be94`
- módosított fájlok (git status): 2

**git diff --stat**

```text
 app/test/widget/notices_test.dart              |   4 +
 codex/reports/game/team_chat_screen.verify.log | 402 ++++++++++++-------------
 2 files changed, 192 insertions(+), 214 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/test/widget/notices_test.dart
 M codex/reports/game/team_chat_screen.verify.log
```

<!-- AUTO_VERIFY_END -->
