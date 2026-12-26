**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `self_hosted_supabase`
* **Kapcsolódó canvas:** `canvases/beta/self_hosted_supabase.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/beta/fill_canvas_self_hosted_supabase.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/beta-self-hosted`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* Az éles Supabase egy VPS-en fut, nem felhős projektként. A kiadási leírás, a kiadási folyamat és a kód ehhez igazodik.

### 2.2 Nem-cél (explicit)
* a VPS kiválasztása és telepítése, a weboldal kiszolgálása.

## 3) Változások összefoglalója
* **Szerver:** `deploy/supabase/` és `docs/setup/vps_supabase.md`.
* **Adatbázis:** alapból zárt új objektumok.
* **Edge Function:** teljes csomagnév.
* **CI:** egyetlen éles környezet a kiadáshoz.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A 24 SQL-ellenőrzés és a 14 Deno-teszt helyben átment.
* Valódi szerveren még semmi nem futott.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 A letöltő függvény a saját szerver import mapjával is betölthető. | PASS | `sync-fixtures/index.ts` | `deno check` a hivatalos `deno.jsonc` fájllal, Deno 2.9.10 és 2.1.4 |
| #2 A meglévő jogosultságok nem változnak, az új objektumok zártak. | PASS | `20261226160000_explicit_api_grants.sql` | `default_privileges_checks.sql`, jogosultságok összevetése |
| #3 Az adatbázis csak a szerverről érhető el. | PASS | `docker-compose.tipsterino.yml` | `docker compose config` |
| #4 A mentés hibánál nem töröl régi mentést. | PASS | `deploy/supabase/backup.sh` | futtatás hibás és jó mentéssel, helyettesített `docker` paranccsal |

## 6) Lokalizáció
Nincs új szöveg.

## 8) Advisory notes
* Külön tesztszerver nincs, ez feltételezés a tulajdonos döntése alapján.
* A weboldalt ugyanaz a Caddy szolgálja majd ki, ennek beállítása hátravan.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T15:23:27+00:00 → 2026-12-26T15:24:27+00:00 (60s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/beta/self_hosted_supabase.verify.log`
- git: `claude/beta-self-hosted@754e9ba`
- módosított fájlok (git status): 20

**git status --porcelain (preview)**

```text
M  .github/workflows/android_release.yml
M  AGENTS.md
M  README.md
A  deploy/supabase/backup.sh
A  deploy/supabase/docker-compose.tipsterino.yml
M  docs/qa/db_checks.md
M  docs/setup/beta_release.md
M  docs/setup/fixtures_sync.md
M  docs/setup/supabase_configuration.md
A  docs/setup/vps_supabase.md
M  supabase/README.md
M  supabase/functions/sync-fixtures/deno.json
M  supabase/functions/sync-fixtures/index.ts
A  supabase/migrations/20261226160000_explicit_api_grants.sql
A  supabase/sql_checks/default_privileges_checks.sql
?? canvases/beta/self_hosted_supabase.md
?? codex/codex_checklist/beta/self_hosted_supabase.md
?? codex/goals/canvases/beta/fill_canvas_self_hosted_supabase.yaml
?? codex/reports/beta/self_hosted_supabase.md
?? codex/reports/beta/self_hosted_supabase.verify.log
```

<!-- AUTO_VERIFY_END -->
