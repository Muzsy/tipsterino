**PASS**

## 1) Meta
* **Task slug:** `challenge_tab_news`
* **Kapcsolódó canvas:** `canvases/notifications/challenge_tab_news.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/notifications/fill_canvas_challenge_tab_news.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-e93s4z`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* A Kihívások oldalon látszik, hogy melyik fülön van új esemény.

### 2.2 Nem-cél (explicit)
* Az események szövege, a listák élő frissítése.

## 3) Változások összefoglalója
* Számláló a Nyitott és a Lezárt fülön.
* Ha nincs nyitott kihívás, de egy lezártban van új, a Lezárt fül nyílik meg.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Telefonon nem próbált.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Számláló azon a fülön, ahol új esemény van | PASS | `challenges_screen.dart`, `challenges_providers.dart` | `challenges_test.dart` |
| #2 A Lezárt nyílik meg, ha csak ott van mit nézni | PASS | `challenges_screen.dart` | `challenges_test.dart` |
| #3 Minden más esetben a Nyitott nyílik meg | PASS | `challenges_screen.dart` | `challenges_test.dart` |

## 6) Lokalizáció
Nincs új szöveg.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T22:52:07+00:00 → 2026-12-26T22:53:44+00:00 (97s)
- parancs: `./scripts/check.sh`
- log: `/root/tipsterino/codex/reports/notifications/challenge_tab_news.verify.log`
- git: `claude/project-thread-e93s4z@d9b0d3f`
- módosított fájlok (git status): 9

**git diff --stat**

```text
 .../presentation/screens/challenges_screen.dart    | 96 +++++++++++++++++-----
 .../presentation/state/challenges_providers.dart   | 23 ++++++
 app/test/widget/challenges_test.dart               | 48 +++++++++++
 docs/core_logic/notifications.md                   |  3 +-
 4 files changed, 147 insertions(+), 23 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/src/features/challenges/presentation/screens/challenges_screen.dart
 M app/lib/src/features/challenges/presentation/state/challenges_providers.dart
 M app/test/widget/challenges_test.dart
 M docs/core_logic/notifications.md
?? canvases/notifications/challenge_tab_news.md
?? codex/codex_checklist/notifications/challenge_tab_news.md
?? codex/goals/canvases/notifications/fill_canvas_challenge_tab_news.yaml
?? codex/reports/notifications/challenge_tab_news.md
?? codex/reports/notifications/challenge_tab_news.verify.log
```

<!-- AUTO_VERIFY_END -->
