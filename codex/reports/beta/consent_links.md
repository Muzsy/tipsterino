**PASS**

## 1) Meta
* **Task slug:** `consent_links`
* **Kapcsolódó canvas:** `canvases/beta/consent_links.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/beta/fill_canvas_consent_links.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/beta-consent-links`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* Az ÁSZF és az adatkezelés megnyitható ott, ahol el kell fogadni.

### 2.2 Nem-cél (explicit)
* a szövegek megírása és közzététele.

## 3) Változások összefoglalója
* **App:** „Megnyitás” gomb a két jelölőnégyzet sorában.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Mindkét szöveg megnyitható a 3. lépésből. | PASS | `sign_up_wizard_step3.dart` | `auth_signup_wizard_step3_test.dart` |
| #2 A megnyitás nem jelöli be az elfogadást. | PASS | `sign_up_wizard_step3.dart` | `auth_signup_wizard_step3_test.dart` |
| #3 Cím nélkül nincs működésképtelen gomb. | PASS | `sign_up_wizard_step3.dart` | `auth_signup_wizard_step3_test.dart` |

## 6) Lokalizáció
Új kulcs: `auth_consent_open`.

## 8) Advisory notes
* A kiadási buildben a `TERMS_URL` és a `PRIVACY_URL` megadása szükséges, különben a gombok nem látszanak.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T16:35:03+00:00 → 2026-12-25T16:36:30+00:00 (87s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/beta/consent_links.verify.log`
- git: `claude/beta-consent-links@dbfcbea`
- módosított fájlok (git status): 13

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                            |  1 +
 app/lib/l10n/app_hu.arb                            |  1 +
 app/lib/l10n/app_localizations.dart                |  6 ++
 app/lib/l10n/app_localizations_en.dart             |  3 +
 app/lib/l10n/app_localizations_hu.dart             |  3 +
 .../presentation/widgets/sign_up_wizard_step3.dart | 22 +++++++
 app/test/widget/auth_signup_wizard_step3_test.dart | 70 ++++++++++++++++++++++
 docs/core_logic/registration_flow.md               |  2 +-
 8 files changed, 107 insertions(+), 1 deletion(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M app/lib/src/features/auth/presentation/widgets/sign_up_wizard_step3.dart
 M app/test/widget/auth_signup_wizard_step3_test.dart
 M docs/core_logic/registration_flow.md
?? canvases/beta/consent_links.md
?? codex/codex_checklist/beta/consent_links.md
?? codex/goals/canvases/beta/fill_canvas_consent_links.yaml
?? codex/reports/beta/consent_links.md
?? codex/reports/beta/consent_links.verify.log
```

<!-- AUTO_VERIFY_END -->
