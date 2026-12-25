**PASS_WITH_NOTES**

## 1) Meta
* **Task slug:** `home_and_profile`
* **Kapcsolódó canvas:** `canvases/beta/home_and_profile.md`
* **Kapcsolódó goal YAML:** `codex/goals/canvases/beta/fill_canvas_home_and_profile.yaml`
* **Futás dátuma:** 2026-12-25
* **Branch / commit:** `claude/beta-home-profile`
* **Fókusz terület:** Mixed

## 2) Scope
### 2.1 Cél
* A főoldal megmutatja, mi történt a felhasználó szelvényeivel és mire fogadhat ma; a profilon statisztika van, és más profilja is megnyitható.

### 2.2 Nem-cél (explicit)
* ranglista és heti helyezés (7. szakasz), az ÁSZF és az adatkezelési szabályzat szövege.

## 3) Változások összefoglalója
* **DB:** `profile_visibility`, `get_profile`, `set_private_profile`, `ticket_stats`.
* **App:** új főoldal, saját és más profilja, avatarválasztó, nyelv, sötét téma, privát profil.
* **Függőség:** `url_launcher` közvetlenül is, eddig a Supabase csomag hozta.

## 4) Verifikáció
* `verify.sh`: lásd az automatikus blokkot.
* Az összes SQL-teszt helyi PostgreSQL 16-on, pótolt Supabase-sémákkal: PASS.
* Valódi Supabase ellen a `CI - DB` futtatja.

## 5) DoD → Evidence Matrix
| DoD pont | Státusz | Bizonyíték | Ellenőrzés |
| --- | ---: | --- | --- |
| #1 A főoldalon látszik a név, az egyenleg, az olvasatlan értesítések száma, legfeljebb 3 nyitott szelvény, a 3 napon belüli eredmény és 3 mai meccs. | PASS | `home_screen.dart`, `home_providers.dart` | `home_screen_test.dart` |
| #2 Egy blokk hibája nem érinti a többit. | PASS | `load_error_card.dart` | `home_screen_test.dart` |
| #3 A statisztika csak lezárt szelvényből számol, a dokumentált szabályokkal. | PASS | `ticket_stats` | `profile_stats_checks.sql` |
| #4 A privát profil statisztikája az API-n át sem kérhető le, a barátok látják. | PASS | `get_profile` | `profile_stats_checks.sql`, `profile_integration_test.dart` |
| #5 Letiltott vagy törölt felhasználónál „A profil nem elérhető” jelenik meg. | PASS | `user_profile_screen.dart` | `profile_screens_test.dart`, `profile_stats_checks.sql` |
| #6 A nyelv és a téma azonnal átvált, és megmarad. | PASS | `display_settings.dart` | `profile_screens_test.dart` |

## 6) Lokalizáció
Új kulcsok magyarul és angolul: `home_*`, `profile_*`, `settings_*`, `service_unavailable`. Törölt: `homeAuthPlaceholder`, `eventsInboxEntry`.

## 8) Advisory notes
* Az ÁSZF, az adatkezelés és a kapcsolat sora csak akkor látszik, ha a build megadja a címét.

<!-- AUTO_VERIFY_START -->
### Automatikus repo gate (verify.sh)

- eredmény: **PASS**
- check.sh exit kód: `0`
- futás: 2026-12-25T15:37:00+00:00 → 2026-12-25T15:37:52+00:00 (52s)
- parancs: `./scripts/check.sh`
- log: `/home/claude/tipsterino/codex/reports/beta/home_and_profile.verify.log`
- git: `claude/beta-home-profile@ab71b07`
- módosított fájlok (git status): 61

**git status --porcelain (preview)**

```text
M  .github/workflows/ci_db.yml
M  app/lib/l10n/app_en.arb
M  app/lib/l10n/app_hu.arb
M  app/lib/l10n/app_localizations.dart
M  app/lib/l10n/app_localizations_en.dart
M  app/lib/l10n/app_localizations_hu.dart
M  app/lib/main.dart
M  app/lib/src/app/app.dart
M  app/lib/src/app/router/app_router.dart
A  app/lib/src/core/config/app_links.dart
A  app/lib/src/core/settings/display_settings.dart
M  app/lib/src/features/auth/presentation/screens/login_screen.dart
M  app/lib/src/features/auth/presentation/screens/sign_up_wizard_screen.dart
M  app/lib/src/features/auth/presentation/widgets/sign_up_wizard_step1.dart
M  app/lib/src/features/auth/presentation/widgets/sign_up_wizard_step2.dart
M  app/lib/src/features/auth/presentation/widgets/sign_up_wizard_step3.dart
M  app/lib/src/features/chat/presentation/screens/chat_screen.dart
M  app/lib/src/features/events/data/user_events_repository.dart
M  app/lib/src/features/events/presentation/screens/events_inbox_screen.dart
A  app/lib/src/features/friends/presentation/friend_error_text.dart
M  app/lib/src/features/friends/presentation/screens/friends_screen.dart
M  app/lib/src/features/friends/presentation/widgets/friend_list_item.dart
M  app/lib/src/features/friends/presentation/widgets/friend_request_item.dart
M  app/lib/src/features/friends/presentation/widgets/friend_search_result_item.dart
M  app/lib/src/features/friends/presentation/widgets/profile_avatar.dart
M  app/lib/src/features/home/presentation/screens/home_screen.dart
A  app/lib/src/features/home/presentation/state/home_providers.dart
A  app/lib/src/features/profile/data/profile_repository.dart
A  app/lib/src/features/profile/domain/user_profile.dart
M  app/lib/src/features/profile/presentation/screens/profile_screen.dart
A  app/lib/src/features/profile/presentation/screens/user_profile_screen.dart
A  app/lib/src/features/profile/presentation/state/profile_providers.dart
A  app/lib/src/features/profile/presentation/widgets/avatar_picker.dart
A  app/lib/src/features/profile/presentation/widgets/stats_card.dart
M  app/lib/src/features/settings/presentation/screens/settings_screen.dart
M  app/lib/src/shared/theme/app_theme.dart
A  app/lib/src/shared/widgets/load_error_card.dart
A  app/lib/src/shared/widgets/not_configured_notice.dart
M  app/pubspec.lock
M  app/pubspec.yaml
A  app/test/integration/profile_integration_test.dart
A  app/test/support/fake_profile_repository.dart
M  app/test/widget/events_inbox_daily_bonus_test.dart
M  app/test/widget/events_inbox_data_flow_test.dart
M  app/test/widget/events_inbox_filter_test.dart
M  app/test/widget/events_inbox_mark_all_read_partial_failure_test.dart
M  app/test/widget/events_inbox_mark_all_read_refresh_lock_test.dart
M  app/test/widget/events_inbox_mark_all_read_test.dart
A  app/test/widget/home_screen_test.dart
A  app/test/widget/profile_screens_test.dart
M  app/test/widget/wallet_screens_test.dart
M  app/test/widgets/friend_search_result_item_test.dart
A  docs/data_model/profile_stats_doc.md
M  docs/qa/db_checks.md
A  supabase/migrations/20261225173000_profile_stats_and_visibility.sql
A  supabase/sql_checks/profile_stats_checks.sql
?? canvases/beta/home_and_profile.md
?? codex/codex_checklist/beta/home_and_profile.md
?? codex/goals/canvases/beta/fill_canvas_home_and_profile.yaml
?? codex/reports/beta/home_and_profile.md
```

<!-- AUTO_VERIFY_END -->
