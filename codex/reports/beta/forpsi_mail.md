**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `forpsi_mail`
* **Kapcsolódó canvas:** `canvases/beta/forpsi_mail.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/beta/fill_canvas_forpsi_mail.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/beta-forpsi-mail`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* A kiadási leírás megadja, hogyan küldje a Supabase a leveleket a `tipsterino.hu` Forpsinál lévő postafiókjából.

### 2.2 Nem-cél (explicit)
* postafiók létrehozása, a Supabase-projektek beállítása.

## 3) Változások összefoglalója
* **Leírás:** SMTP-adatok, küldési korlátok, SPF, DKIM és DMARC.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Valódi levélküldés még nem volt, mert nincs postafiók és Supabase-projekt.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 A beállítás minden mezője szerepel, forrással. | PASS | `docs/setup/beta_release.md` | a Forpsi súgója |

## 6) Lokalizáció
Nincs új szöveg.

## 8) Advisory notes
* A `noreply@tipsterino.hu` cím javaslat.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T16:36:32+00:00 → 2026-12-25T16:37:36+00:00 (64s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/beta/forpsi_mail.verify.log`
- git: `claude/beta-forpsi-mail@9350206`
- módosított fájlok (git status): 6

**git status --porcelain (preview)**

```text
M  docs/setup/beta_release.md
?? canvases/beta/forpsi_mail.md
?? codex/codex_checklist/beta/forpsi_mail.md
?? codex/goals/canvases/beta/fill_canvas_forpsi_mail.yaml
?? codex/reports/beta/forpsi_mail.md
?? codex/reports/beta/forpsi_mail.verify.log
```

<!-- AUTO_VERIFY_END -->
