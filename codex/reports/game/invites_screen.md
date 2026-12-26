**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `invites_screen`
* **Kapcsolódó canvas:** `canvases/game/invites_screen.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/game/fill_canvas_invites_screen.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-mf3605`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* A felhasználó megoszthatja a saját meghívólinkjét, és aki megnyitja, regisztrálhat vele vagy barátkérést kap.

### 2.2 Nem-cél (explicit)
* csapatmeghívó, jutalom a meghívásért, a telefonos app megnyitása a linkről.

## 3) Változások összefoglalója
* Barátok meghívása (`/invite-friends`): megosztás, másolás, új link kérése megerősítés után. A Barátok képernyőről nyílik.
* A link oldala (`/meghivo/<kód>`): vendég is látja, ki hívta meg. Regisztrációnál a kód a szerverre kerül, belépés után a link oldala jön vissza.
* A megosztáshoz új csomag kell: `share_plus`. Ha a böngésző nem tud megosztani, a link a vágólapra kerül.
* A szabályok: `docs/core_logic/invites.md`.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A képernyők képe mindkét kinézetben, 390 és 1360 képpont szélesen átnézve.
* Valódi Supabase-zel és valódi telefonon nem próbált.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Saját link megosztása, másolása, cseréje | PASS | `invite_friends_screen.dart` | `invites_test.dart` |
| #2 A link oldala vendégnek és tagnak | PASS | `invite_landing_screen.dart` | `invites_test.dart` |
| #3 A kód a regisztrációval elmegy | PASS | `signup_wizard_provider.dart` | `invites_test.dart` |
| #4 Érvénytelen kód és hiba | PASS | `invite_landing_screen.dart` | `invites_test.dart` |

## 6) Lokalizáció
Új kulcsok magyarul és angolul: `invites_*`.

## 8) Advisory notes
* Ha a vendég a regisztráció közben újratölti az oldalt, a linket újra meg kell nyitnia, mert a kód csak a memóriában él.
* A telefonos app a linkről még nem nyílik meg, ehhez a kiadási aláíró kulcs kell.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T19:56:07+00:00 → 2026-12-26T19:57:57+00:00 (110s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/game/invites_screen.verify.log`
- git: `local/invite@a1779d4`
- módosított fájlok (git status): 6

**git diff --stat**

```text
 app/lib/l10n/app_en.arb                      |   5 +-
 app/lib/l10n/app_hu.arb                      |   5 +-
 app/lib/l10n/app_localizations.dart          | 132 ++++++++
 app/lib/l10n/app_localizations_en.dart       |  74 +++++
 app/lib/l10n/app_localizations_hu.dart       |  74 +++++
 codex/reports/game/invites_screen.verify.log | 432 ++++++++++++++++++++++++---
 6 files changed, 669 insertions(+), 53 deletions(-)
```

**git status --porcelain (preview)**

```text
 M app/lib/l10n/app_en.arb
 M app/lib/l10n/app_hu.arb
 M app/lib/l10n/app_localizations.dart
 M app/lib/l10n/app_localizations_en.dart
 M app/lib/l10n/app_localizations_hu.dart
 M codex/reports/game/invites_screen.verify.log
```

<!-- AUTO_VERIFY_END -->
