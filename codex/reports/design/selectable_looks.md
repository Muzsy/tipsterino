**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `selectable_looks`
* **Kapcsolódó canvas:** `canvases/design/selectable_looks.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/design/fill_canvas_selectable_looks.yaml`
* **Futás dátuma:** 2026-12-26
* **Branch / commit:** `claude/project-thread-mf3605`
* **Fókusz terület:** UI

## 2) Scope
### 2.1 Cél
* Két választható, bővíthető kinézet világos és sötét móddal, és az oldalak átszabása.

### 2.2 Nem-cél (explicit)
* Ranglista, feladatok és kihívások képernyői, logó, közösségi menüpont.

## 3) Változások összefoglalója
* **Téma:** `AppLook`, `LookPalette`, `AppSkin`, `AppTheme.of(look, brightness)`, klubszínek.
* **Oldalak:** menü, főoldal, meccsek, szelvény, belépés előtti oldalak; a többi a témából kapja az új stílust.
* **Új függőség:** `flutter_svg`.
* **Betűk:** Baloo 2, Nunito Sans, Barlow, Barlow Condensed (SIL OFL 1.1), latin betűkre vágva.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* A valódi képernyők képe mindkét kinézetben és módban, 390 és 1360 képpont szélesen átnézve.
* Valódi telefonon és valódi Supabase-zel nem próbált.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 Választó | PASS | `display_settings.dart`, `settings_screen.dart` | `look_test.dart` |
| #2 Módok, kontraszt | PASS | `looks/` | `look_test.dart` |
| #3 Bővíthetőség | PASS | `app_look.dart`, `style_guide.md` | `look_test.dart` |
| #4 Regisztráció | PASS | `auth_page.dart`, `sign_up_wizard_screen.dart` | képernyőképek |
| #5 Széles és keskeny ablak | PASS | `app_shell.dart`, `matches_screen.dart` | `wide_window_test.dart`, `matches_screen_test.dart` |
| #6 Minták | PASS | `ranking_row.dart`, `challenge_card.dart` | `look_test.dart` |
| #7 Saját fájlok | PASS | `app/fonts/`, `app/assets/looks/` | `pubspec.yaml` |

## 6) Lokalizáció
HU és EN kulcsok együtt bővültek.

## 8) Advisory notes
* A klubszínek táblája kézzel készült; új vagy hibás klub egy sor a `team_colors.dart` fájlban.
* Az új regisztrálók alap avatarja a róka, a betűk választhatók maradtak.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-26T19:21:14+00:00 → 2026-12-26T19:22:36+00:00 (82s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/design/selectable_looks.verify.log`
- git: `claude/project-thread-mf3605@f6383f7`
- módosított fájlok (git status): 106

**git status --porcelain (preview)**

```text
A  app/assets/looks/stands/avatars/bear.svg
A  app/assets/looks/stands/avatars/bunny.svg
A  app/assets/looks/stands/avatars/cat.svg
A  app/assets/looks/stands/avatars/fox.svg
A  app/assets/looks/stands/avatars/frog.svg
A  app/assets/looks/stands/avatars/owl.svg
A  app/assets/looks/stands/banner.svg
A  app/assets/looks/stands/panel.svg
A  app/assets/looks/stickers/avatars/bear.svg
A  app/assets/looks/stickers/avatars/bunny.svg
A  app/assets/looks/stickers/avatars/cat.svg
A  app/assets/looks/stickers/avatars/fox.svg
A  app/assets/looks/stickers/avatars/frog.svg
A  app/assets/looks/stickers/avatars/owl.svg
A  app/assets/looks/stickers/banner.svg
A  app/assets/looks/stickers/panel.svg
A  app/fonts/Baloo2-Bold.ttf
A  app/fonts/Baloo2-ExtraBold.ttf
A  app/fonts/Baloo2-OFL.txt
A  app/fonts/Barlow-Bold.ttf
A  app/fonts/Barlow-OFL.txt
A  app/fonts/Barlow-Regular.ttf
A  app/fonts/Barlow-SemiBold.ttf
A  app/fonts/BarlowCondensed-Bold.ttf
A  app/fonts/BarlowCondensed-ExtraBold.ttf
A  app/fonts/NunitoSans-Bold.ttf
A  app/fonts/NunitoSans-OFL.txt
A  app/fonts/NunitoSans-Regular.ttf
A  app/fonts/NunitoSans-SemiBold.ttf
M  app/lib/l10n/app_en.arb
M  app/lib/l10n/app_hu.arb
M  app/lib/l10n/app_localizations.dart
M  app/lib/l10n/app_localizations_en.dart
M  app/lib/l10n/app_localizations_hu.dart
M  app/lib/src/app/app.dart
M  app/lib/src/app/router/app_router.dart
M  app/lib/src/app/router/app_shell.dart
M  app/lib/src/core/settings/display_settings.dart
M  app/lib/src/features/auth/presentation/screens/auth_callback_screen.dart
M  app/lib/src/features/auth/presentation/screens/forgot_password_screen.dart
M  app/lib/src/features/auth/presentation/screens/login_screen.dart
M  app/lib/src/features/auth/presentation/screens/reset_password_screen.dart
M  app/lib/src/features/auth/presentation/screens/sign_up_wizard_screen.dart
M  app/lib/src/features/auth/presentation/screens/verify_email_pending_screen.dart
M  app/lib/src/features/auth/presentation/state/signup_wizard_provider.dart
A  app/lib/src/features/auth/presentation/widgets/auth_page.dart
M  app/lib/src/features/auth/presentation/widgets/sign_up_wizard_step1.dart
M  app/lib/src/features/auth/presentation/widgets/sign_up_wizard_step2.dart
M  app/lib/src/features/auth/presentation/widgets/sign_up_wizard_step3.dart
M  app/lib/src/features/bets/bets.dart
M  app/lib/src/features/bets/presentation/screens/bet_slip_screen.dart
M  app/lib/src/features/bets/presentation/screens/bets_screen.dart
M  app/lib/src/features/bets/presentation/screens/ticket_screen.dart
M  app/lib/src/features/bets/presentation/widgets/bet_pick_tile.dart
A  app/lib/src/features/bets/presentation/widgets/bet_slip_form.dart
M  app/lib/src/features/bets/presentation/widgets/label_value_row.dart
M  app/lib/src/features/bets/presentation/widgets/stake_field.dart
M  app/lib/src/features/bets/presentation/widgets/ticket_card.dart
M  app/lib/src/features/events/presentation/screens/events_inbox_screen.dart
M  app/lib/src/features/friends/presentation/screens/friends_screen.dart
```

<!-- AUTO_VERIFY_END -->
