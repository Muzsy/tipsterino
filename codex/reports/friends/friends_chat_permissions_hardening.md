**FAIL** (ideiglenes: a `CI - DB` eredménye még hiányzik)

## 1) Meta
* **Task slug:** `friends_chat_permissions_hardening`
* **Kapcsolódó canvas:** `canvases/friends/friends_chat_permissions_hardening.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/friends/fill_canvas_friends_chat_permissions_hardening.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/project-thread-hm4nw3`
* **Fókusz terület:** DB | Mixed

## 2) Scope
### 2.1 Cél
* A barátkérések és üzenetek szabályait az adatbázis tartsa be.
* A két tábla élőben frissüljön.

### 2.2 Nem-cél (explicit)
* Tiltás, jelentés, távoli adatbázis módosítása.

## 3) Változások összefoglalója
* **DB:** `20261225120000_friends_chat_permissions_hardening.sql`, `friends_chat_permissions_checks.sql`.
* **State / Logic:** `chat_repository.dart`, `chat_exception.dart`, `friends_repository.dart`, `friend_search_result.dart`.
* **UI:** `chat_screen.dart`, `friend_search_result_item.dart`.
* **Tesztek:** chat integrációs, repository-, friends keresési és widget tesztek.

## 4) Verifikáció
* `./scripts/verify.sh --report codex/reports/friends/friends_chat_permissions_hardening.md`: lásd az automatikus blokkot.
* SQL-tesztek helyi PostgreSQL 16-on, pótolt `auth` sémával: a migráció előtt FAIL, utána mind a 15 fájl PASS.
* Ellenpróba: hét szabályt egyenként visszalazítva a teszt mind a hétszer elbukott.
* Valódi Supabase ellen a `CI - DB` futtatja az SQL- és az integrációs teszteket.

## 5) DoD → Evidence Matrix
A migráció: `supabase/migrations/20261225120000_friends_chat_permissions_hardening.sql`.

| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 Csak `pending` kérés jön létre | PASS | migráció `L51-L56` | Az insert policy rögzíti az állapotot. | SQL-teszt, integrációs teszt |
| #2 Csak a címzett válaszol, a résztvevők rögzítettek | PASS | migráció `L42`, `L59-L66` | Csak a `status` oszlop írható, és csak függő kérésnél. | SQL-teszt, integrációs teszt |
| #3 Egy pár egyszer szerepel | PASS | migráció `L27-L28` | Egyedi index a rendezett párra. | SQL-teszt, integrációs teszt |
| #4 Csak a címzett ír, csak `read_at`-ot | PASS | migráció `L85`, `L113-L120` | Oszlopszintű GRANT és policy. | SQL-teszt, integrációs teszt |
| #5 Üzenet csak barátnak | PASS | migráció `L94-L111` | Az insert policy elfogadott kapcsolatot kér. | SQL-teszt, integrációs teszt |
| #6 Élő frissítés | FÜGGŐBEN (CI fut) | migráció `L128-L144` | Mindkét tábla a publikációban; az üzeneteket élő teszt is ellenőrzi. | SQL-teszt, integrációs teszt |
| #7 SQL-teszt a tiltott műveletekre | PASS | `supabase/sql_checks/friends_chat_permissions_checks.sql` | Minden tiltott művelet elbukását elvárja. | `check_db.sh` |

## 6) Lokalizáció
| key | hu | en | used_in |
| --- | --- | --- | --- |
| `chat_error_not_friends` | Csak a barátaidnak küldhetsz üzenetet. | You can only send messages to your friends. | `chat_screen.dart` |

## 8) Advisory notes
* (Termék) Ákos döntésére vár: az elutasított kérő újraküldhet-e, és törölhető-e üzenet.
* (UX) Bejövő kérésnél a kereső még mindig „Kérés küldése” gombot mutat, amely hibaüzenetet ad; itt elfogadás gomb lenne jobb.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T12:18:27+00:00 → 2026-12-25T12:19:01+00:00 (34s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/friends/friends_chat_permissions_hardening.verify.log`
- git: `claude/project-thread-hm4nw3@aed5363`
- módosított fájlok (git status): 8

**git status --porcelain (preview)**

```text
?? canvases/ci/green_ci_baseline.md
?? canvases/friends/
?? codex/codex_checklist/ci/green_ci_baseline.md
?? codex/codex_checklist/friends/
?? codex/goals/canvases/ci/fill_canvas_green_ci_baseline.yaml
?? codex/goals/canvases/friends/
?? codex/reports/ci/green_ci_baseline.md
?? codex/reports/friends/
```

<!-- AUTO_VERIFY_END -->
