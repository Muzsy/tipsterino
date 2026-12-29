**PASS**

## 1) Meta
* **Task slug:** `one_notice_per_chat`
* **Kapcsolódó canvas:** `canvases/notifications/one_notice_per_chat.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/notifications/fill_canvas_one_notice_per_chat.yaml`
* **Futás dátuma:** 2026-12-29
* **Branch / commit:** `claude/project-thread-e93s4z`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* Egy olvasatlan beszélgetésről egy jelzés maradjon.

### 2.2 Nem-cél (explicit)
* A harang sorai és számlálója, mert már beszélgetésenként egyet mutatnak.

## 3) Változások összefoglalója
* **App:** a felugró sáv csak az első olvasatlan üzenetnél jelenik meg.
* **DB:** az ismétlés egy óra helyett egy nap múlva.
* **Worker:** az új értesítés előtt bezárja ugyanannak a beszélgetésnek a régi értesítését.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* `push_checks.sql` helyi Postgresen: PASS. A worker Chromiumban: két küldés után egy értesítés. Valódi iPhone-on nem próbált.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `notice_host.dart` | `notices_test.dart` |
| #2 | PASS | `20261229100000_one_push_per_chat.sql` | `push_checks.sql` |
| #3 | PASS | `push-worker.js` | Chromium, kézi futtatás |

## 6) Lokalizáció
Nincs új kulcs.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-29T09:13:44+00:00 → 2026-12-29T09:15:50+00:00 (126s)
- parancs: `./scripts/check.sh`
- log: `/root/tipsterino/codex/reports/notifications/one_notice_per_chat.verify.log`
- git: `claude/project-thread-e93s4z@2bb0977`
- módosított fájlok (git status): 12

**git diff --stat**

```text
 .../presentation/widgets/notice_host.dart          |  7 ++--
 app/test/widget/notices_test.dart                  | 46 +++++++++++++++++++++-
 app/web/push-worker.js                             |  4 ++
 docs/core_logic/notifications.md                   |  2 +-
 docs/core_logic/push.md                            |  2 +-
 supabase/sql_checks/push_checks.sql                | 15 ++++++-
 6 files changed, 67 insertions(+), 9 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/features/notifications/presentation/widgets/notice_host.dart
 M app/test/widget/notices_test.dart
 M app/web/push-worker.js
 M docs/core_logic/notifications.md
 M docs/core_logic/push.md
 M supabase/sql_checks/push_checks.sql
?? canvases/notifications/one_notice_per_chat.md
?? codex/codex_checklist/notifications/one_notice_per_chat.md
?? codex/goals/canvases/notifications/fill_canvas_one_notice_per_chat.yaml
?? codex/reports/notifications/one_notice_per_chat.md
?? codex/reports/notifications/one_notice_per_chat.verify.log
?? supabase/migrations/20261229100000_one_push_per_chat.sql
```

<!-- AUTO_VERIFY_END -->
