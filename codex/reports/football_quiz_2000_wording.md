**PASS**

## Meta

- Task slug: `football_quiz_2000_wording`
- Canvas: `canvases/football_quiz_2000_wording.md`
- Goal: `codex/goals/canvases/fill_canvas_football_quiz_2000_wording.yaml`
- Dátum: 2027-01-02
- Kiindulás: `main`, `c3d966a`
- Fókusz: DB, lokalizáció

## Scope

A 2000-es BL-döntő kérdésének szövegjavítása magyarul és angolul.

## Változások

- Adatbázis: `supabase/migrations/20270102000500_football_quiz_2000_wording.sql`.
- Dokumentáció és QA: `canvases/football_quiz_2000_wording.md`, `codex/goals/canvases/fill_canvas_football_quiz_2000_wording.yaml`, `codex/codex_checklist/football_quiz_2000_wording.md`, `codex/reports/football_quiz_2000_wording.md`, `codex/reports/football_quiz_2000_wording.verify.log`.

## Verifikáció

- `./scripts/verify.sh --report codex/reports/football_quiz_2000_wording.md` → PASS, 874 Flutter-teszt.
- A teszt VPS-en a visszagörgetett próba egyetlen sort érintett. Az alkalmazás után mindkét kérdésszöveg ellenőrizve. Az összes többi kérdésadat ellenőrzőösszege kiadás előtt és után egyezett.
- A `football_quiz_voice_checks.sql` és a `football_quiz_distractors_checks.sql` átment a teszt VPS-en. A kiszolgált webes build `2033835`.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2027-01-02T01:01:53+01:00 → 2027-01-02T01:05:55+01:00 (242s)
- parancs: `./scripts/check.sh`
- log: `/home/muszy/projects/tipsterino-vps/codex/reports/football_quiz_2000_wording.verify.log`
- git: `main@c3d966a`
- módosított fájlok (git status): 6

**git status --porcelain (preview)**

```text
?? canvases/football_quiz_2000_wording.md
?? codex/codex_checklist/football_quiz_2000_wording.md
?? codex/goals/canvases/fill_canvas_football_quiz_2000_wording.yaml
?? codex/reports/football_quiz_2000_wording.md
?? codex/reports/football_quiz_2000_wording.verify.log
?? supabase/migrations/20270102000500_football_quiz_2000_wording.sql
```

<!-- AUTO_VERIFY_END -->

## DoD → Evidence Matrix

| Pont | Bizonyíték |
| --- | --- |
| A magyar és angol kérdésszöveg javítva | `supabase/migrations/20270102000500_football_quiz_2000_wording.sql` |
| A javítás elérhető a tesztoldalon | Egy célzott migráció, a két új szöveg ellenőrizve a teszt VPS adatbázisában. |

## Advisory notes

—
