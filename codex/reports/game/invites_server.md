**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `invites_server`
* **Kapcsolódó canvas:** `canvases/game/invites_server.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_invites_server.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/jatek-meghivo`
* **Fókusz terület:** DB

## 2) Scope
### 2.1 Cél
* A meghívókód szerveroldala.

### 2.2 Nem-cél (explicit)
* A link oldala, a kód átadása a regisztrációs űrlapból, az app megnyitása linkről, megosztás gomb, csapatmeghívó.

## 3) Változások összefoglalója
* **DB:** `invites` tábla, `get_invite_code`, `replace_invite_code`, `get_invite`, `redeem_invite`, két trigger.
* **CI:** integrációs teszt valódi regisztrációval.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az összes SQL-teszt helyi PostgreSQL 16 ellen, pótolt Supabase-sémákkal: PASS. Valódi Supabase ellen a `CI - DB` futtatja.

## 5) DoD → Evidence Matrix
Migráció: `supabase/migrations/20261227000000_invites.sql`. SQL-teszt: `supabase/sql_checks/invites_checks.sql`.

| DoD pont | Státusz | Bizonyíték | Magyarázat | Ellenőrzés |
| --- | ---: | --- | --- | --- |
| #1 Egyszeri kérés | PASS | `redeem_invite_on_confirmation` | Csak az első megerősítés számít. | SQL-teszt, integrációs teszt |
| #2 Hibatűrő regisztráció | PASS | `request_from_inviter` | Váratlan hibával is kipróbálva. | SQL-teszt, integrációs teszt |
| #3 Tiltás | PASS | `request_from_inviter` | A válasz a hibás kódéval azonos. | SQL-teszt |
| #4 A kód kezelése | PASS | `replace_invite_code` | 10 véletlen karakter, korlátozott próbálkozás. | SQL-teszt |

## 8) Advisory notes
* A linknek még nincs oldala, az a képernyőkkel készül.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T19:17:55+00:00 → 2026-12-26T19:18:46+00:00 (51s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/invites_server.verify.log`
- git: `claude/jatek-meghivo@850115e`
- módosított fájlok (git status): 12

**git diff --stat**

```text
 .github/workflows/ci_db.yml         | 3 +++
 app/test/support/live_supabase.dart | 6 +++++-
 docs/qa/db_checks.md                | 3 +++
 3 files changed, 11 insertions(+), 1 deletion(-)
```

**git status --porcelain (preview)**

```text
 M .github/workflows/ci_db.yml
 M app/test/support/live_supabase.dart
 M docs/qa/db_checks.md
?? app/test/integration/invites_integration_test.dart
?? canvases/game/invites_server.md
?? codex/codex_checklist/game/invites_server.md
?? codex/goals/canvases/game/fill_canvas_invites_server.yaml
?? codex/reports/game/invites_server.md
?? codex/reports/game/invites_server.verify.log
?? docs/core_logic/invites.md
?? supabase/migrations/20261227000000_invites.sql
?? supabase/sql_checks/invites_checks.sql
```

<!-- AUTO_VERIFY_END -->
