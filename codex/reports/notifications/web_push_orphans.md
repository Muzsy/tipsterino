**PASS**

## 1) Meta
* **Task slug:** `web_push_orphans`
* **Kapcsolódó canvas:** `canvases/notifications/web_push_orphans.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/notifications/fill_canvas_web_push_orphans.yaml`
* **Futás dátuma:** 2026-12-28
* **Branch / commit:** `claude/project-thread-e93s4z`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* Az árva értesítési feliratkozások eltüntetése.

### 2.2 Nem-cél (explicit)
* A küldés módosítása.

## 3) Változások összefoglalója
* **DB:** `seen_on`, `confirm_push_subscription()`, a mostani árva sor egyszeri törlése.
* **App:** minden megnyitáskor és előtérbe kerüléskor jelzi, hogy a böngésző él.
* **Jogi szöveg:** az új adat és a törlés szabálya.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* `push_checks.sql` helyi Postgresen: PASS. Valódi iPhone-on nem próbált.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 | PASS | `20261228234500_push_orphans.sql` | `push_checks.sql` |
| #2 | PASS | `push_provider.dart`, migráció | `push_checks.sql`, `push_test.dart` |
| #3 | PASS | migráció | `push_checks.sql` |
| #4 | PASS | `adatkezeles.html` | kézi átnézés |

## 6) Lokalizáció
Nincs új kulcs.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-28T23:39:29+00:00 → 2026-12-28T23:42:10+00:00 (161s)
- parancs: `./scripts/check.sh`
- log: `/root/tipsterino/codex/reports/notifications/web_push_orphans.verify.log`
- git: `claude/project-thread-e93s4z@1a6f045`
- módosított fájlok (git status): 13

**git diff --stat**

```text
 .../notifications/data/push_repository.dart        | 38 ++++++++++++++--------
 .../presentation/state/push_provider.dart          |  5 +--
 .../presentation/widgets/notice_host.dart          |  3 +-
 app/test/widget/push_test.dart                     | 38 ++++++++++++++++++++--
 docs/core_logic/push.md                            |  5 +++
 site/pages/adatkezeles.html                        |  2 +-
 supabase/sql_checks/push_checks.sql                | 28 +++++++++++++++-
 7 files changed, 97 insertions(+), 22 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/features/notifications/data/push_repository.dart
 M app/lib/src/features/notifications/presentation/state/push_provider.dart
 M app/lib/src/features/notifications/presentation/widgets/notice_host.dart
 M app/test/widget/push_test.dart
 M docs/core_logic/push.md
 M site/pages/adatkezeles.html
 M supabase/sql_checks/push_checks.sql
?? canvases/notifications/web_push_orphans.md
?? codex/codex_checklist/notifications/web_push_orphans.md
?? codex/goals/canvases/notifications/fill_canvas_web_push_orphans.yaml
?? codex/reports/notifications/web_push_orphans.md
?? codex/reports/notifications/web_push_orphans.verify.log
?? supabase/migrations/20261228234500_push_orphans.sql
```

<!-- AUTO_VERIFY_END -->
