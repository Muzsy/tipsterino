**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `match_feed_server`
* **Kapcsolódó canvas:** `canvases/game/match_feed_server.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_match_feed_server.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-1du6y9`
* **Fókusz terület:** adatbázis

## 2) Scope
### 2.1 Cél
* Meccskártyák a barátok tippjeivel, reakciók, kikapcsolható megosztás.

### 2.2 Nem-cél (explicit)
* Képernyő, az adatkezelési tájékoztató módosítása, bekapcsolás.

## 3) Változások összefoglalója
* Új függvények: `get_match_feed`, `react_to_tip`, `get_tips_shared`, `set_tips_shared`; új tábla: `tip_reactions`.
* `feed_enabled = 0`: a felhasználók semmit nem vesznek észre belőle.
* A szabályok: `docs/core_logic/match_feed.md`.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Helyi Supabase-adatbázison minden `supabase/sql_checks/*.sql` lefutott, a Realtime és a Storage nélkül; a teljes környezetet a `ci_db.yml` ellenőrzi.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Kikapcsolva semmit nem ad, a bekapcsolás előtti tipp később sem jelenik meg | PASS | `feed_since()` | `match_feed_checks.sql` |
| #2 A kezdés előtt csak a szám, utána a tipp; tét és nyeremény soha | PASS | `get_match_feed()` | `match_feed_checks.sql` |
| #3 Kikapcsolható megosztás; tiltás és barátság vége elrejt | PASS | `friends_sharing_tips()`, `friends_delete_reactions` | `match_feed_checks.sql` |
| #4 Reakciók, naponta egy eseménnyel | PASS | `react_to_tip()` | `match_feed_checks.sql` |
| #5 Névtelen megoszlás csak elég tippelőnél | PASS | `tip_shares()` | `match_feed_checks.sql` |

## 6) Lokalizáció
Nincs új szöveg.

## 8) Advisory notes
* A meccsadat félóránként frissül. Ha egy meccset a tervezett kezdés után halasztanak el, a tippek a következő frissítésig látszanak.
* Egyetlen barátnál a „1 barátod tippelt” elárulja, ki tippelt, de azt nem, hogy mire.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T22:34:03+00:00 → 2026-12-26T22:36:30+00:00 (147s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/match_feed_server.verify.log`
- git: `claude/project-thread-1du6y9@552b551`
- módosított fájlok (git status): 12

**git diff --stat**

```text
 docs/data_model/app_settings_table_doc.md | 2 ++
 docs/data_model/profile_stats_doc.md      | 2 +-
 docs/data_model/user_events_table_doc.md  | 1 +
 docs/qa/db_checks.md                      | 3 +++
 4 files changed, 7 insertions(+), 1 deletion(-)
```

**git status --porcelain (preview)**

```text
 M docs/data_model/app_settings_table_doc.md
 M docs/data_model/profile_stats_doc.md
 M docs/data_model/user_events_table_doc.md
 M docs/qa/db_checks.md
?? canvases/game/match_feed_server.md
?? codex/codex_checklist/game/match_feed_server.md
?? codex/goals/canvases/game/fill_canvas_match_feed_server.yaml
?? codex/reports/game/match_feed_server.md
?? codex/reports/game/match_feed_server.verify.log
?? docs/core_logic/match_feed.md
?? supabase/migrations/20261227030000_match_feed.sql
?? supabase/sql_checks/match_feed_checks.sql
```

<!-- AUTO_VERIFY_END -->
