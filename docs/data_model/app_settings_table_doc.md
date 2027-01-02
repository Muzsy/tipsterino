# Supabase – `app_settings` tábla

## 🎯 Funkció
A szerveren módosítható határértékek közös tárolója. Az appban egyik érték sem szerepelhet beégetve.

A két bónusz összege a `reward_definitions` táblában marad; a `get_app_settings()` ezeket is visszaadja `signup_bonus_amount` és `daily_bonus_amount` néven (kikapcsolt bónusznál 0).

## Kezdőértékek
| key | value | Szakasz |
| --- | ---: | --- |
| `stake_min`, `stake_max` | 10, 500 | 4 |
| `payout_max` | 100000 | 4 |
| `ticket_max_tips` | 12 | 4 |
| `bet_close_minutes` | 2 | 3–4 |
| `odds_stale_hours` | 6 | 3–4 |
| `odds_refresh_minutes` | 120 | 7 |
| `fill_days_below` | 0 | 7 |
| `postponed_wait_hours` | 48 | 5 |
| `leaderboard_min_tickets` | 3 | 7 |
| `feed_enabled` | 0 | 7 |
| `feed_min_tippers` | 10 | 7 |
| `tasks_per_day`, `tasks_per_week` | 3, 3 | 7 |
| `xp_level_step` | 100 | 7 |
| `challenge_min_matches`, `challenge_max_matches` | 3, 5 | 7 |
| `challenges_per_day`, `challenge_declines_per_friend` | 2, 2 | 7 |
| `challenge_win_xp` | 30 | 7 |
| `teams_enabled` | 0 (kikapcsolva) | 7 |
| `team_max_members`, `team_idle_days` | 10, 14 | 7 |
| `team_round_matches`, `team_round_min_matches` | 5, 3 | 7 |
| `team_min_tippers` | 3 | 7 |
| `team_win_xp` | 30 | 7 |
| `match_data_enabled`, `club_crests_enabled` | 0, 0 (kikapcsolva) | 7 |
| `daily_question_enabled`, `daily_question_xp` | 0 (kikapcsolva), 10 | 7 |
| `badges_enabled` | 0 (kikapcsolva) | 7 |
| `machine_enabled` | 0 (kikapcsolva) | 7 |
| `home_highlights_enabled` | 0 (kikapcsolva) | 7 |
| `play_tab_enabled` | 0 (kikapcsolva) | 7 |
| `play_hub_enabled` | 0 (kikapcsolva) | 7 |
| `guide_enabled` | 0 (kikapcsolva) | 7 |
| `slip_challenge_enabled` | 0 (kikapcsolva) | 7 |
| `free_tips_in_tasks` | 0 (kikapcsolva) | 7 |
| `machine_round_matches`, `machine_round_min_matches`, `machine_win_xp` | 5, 3, 30 | 7 |
| `machine_games_enabled`, `machine_games_per_day` | 0, 1 | 7 |
| `machine_game_win_xp` | 10 | 7 |
| `cups_enabled` | 0 (kikapcsolva) | 7 |
| `cup_min_players`, `cup_max_players` | 4, 16 | 7 |
| `cup_week_matches`, `cup_day_matches` | 5, 3 | 7 |
| `beta_perk_notice_enabled` | 0 (kikapcsolva) | 7 |
| `cups_per_organiser`, `cup_waiting_days` | 2, 14 | 7 |
| `own_shirt_enabled` | 0 (kikapcsolva) | 7 |
| `monthly_gifts_enabled` | 0 (kikapcsolva) | 7 |
| `tip_helper_enabled` | 0 (kikapcsolva) | 7 |
| `tip_helper_min_tips` | 5 | 7 |
| `membership_enabled`, `membership_abroad_enabled` | 0, 0 (kikapcsolva) | 7 |
| `member_machine_games_per_day`, `member_challenges_per_day` | 5, 10 | 7 |
| `surprises_enabled` | 0 (kikapcsolva) | 7 |
| `first_players_enabled`, `first_players_max` | 0 (lezárva), 1000 | 7 |
| `shop_enabled` | 0 (kikapcsolva) | 7 |
| `shop_game_points`, `shop_win_points` | 1, 1 | 7 |
| `shop_challenges_per_week`, `shop_same_friend_per_week`, `shop_machine_per_week` | 3, 2, 3 | 7 |
| `penalty_duels_enabled` | 0 (kikapcsolva) | 7 |
| `penalty_machine_per_day`, `member_penalty_machine_per_day`, `penalty_first_win_xp` | 3, 10, 5 | 7 |
| `penalty_answer_hours`, `penalty_invite_seconds`, `penalty_turn_seconds`, `penalty_refusals_per_friend` | 24, 120, 10, 3 | 7 |
| `shop_penalties_per_week`, `shop_penalty_points` | 3, 1 | 7 |
| `more_less_enabled` | 0 (kikapcsolva) | 7 |
| `more_less_machine_per_day`, `member_more_less_machine_per_day` | 3, 10 | 7 |
| `more_less_answer_hours`, `more_less_lobby_seconds`, `more_less_question_seconds` | 24, 120, 10 | 7 |
| `more_less_repeat_days`, `more_less_min_matches` | 30, 6 | 7 |
| `card_battle_enabled` | 0 (kikapcsolva) | 7 |
| `card_battle_machine_per_day`, `member_card_battle_machine_per_day` | 3, 10 | 7 |
| `card_battle_answer_hours`, `card_battle_invite_seconds`, `card_battle_turn_seconds` | 24, 120, 15 | 7 |
| `football_quiz_enabled`, `football_quiz_challenges_enabled`, `football_quiz_machine_enabled` | 0, 0, 0 (kikapcsolva) | 7 |
| `football_quiz_answer_hours`, `football_quiz_machine_per_day`, `member_football_quiz_machine_per_day` | 24, 3, 10 | 7 |
| `ticket_rescue_enabled` | 0 (kikapcsolva) | 7 |
| `ticket_rescue_price`, `ticket_rescue_max_payout`, `ticket_rescues_per_month` | 30, 300, 1 | 7 |
| `ticket_rescue_min_tips`, `ticket_rescue_days` | 3, 7 | 7 |
| `forum_topics_per_day`, `forum_posts_per_minute` | 5, 5 | 7 |
| `forum_edit_minutes` | 15 | 7 |
| `forum_hide_reports` | 3 | 7 |

## 🧠 Szabályok
- Olvasás a szerveren: `public.app_setting('stake_max')`, ismeretlen kulcsnál hibát dob. Az appban: `appSettingsProvider` (`get_app_settings()`, vendég is hívhatja).
- Módosítani az admin tud a kezelőfelületen (`staff_change_setting()`, `docs/core_logic/admin.md`), vagy az adatbázis tulajdonosa a szerveren.
- Az értéknek `min_value` és `max_value` közé kell esnie, továbbá `stake_min ≤ stake_max ≤ payout_max`. Ha két összefüggő érték együtt változik, egyetlen `UPDATE` utasításban kell.
- Minden változás az `app_settings_log` táblába kerül, a `reward_definitions` módosításai is. A `changed_by` az admin azonosítója; a Supabase Studióból vagy SQL-ből végzett módosításnál `postgres`.
- `odds_stale_hours`: ennyi órával az utolsó sikeres letöltés után nem lehet a meccsre fogadni (`docs/data_model/fixtures_and_odds_table_doc.md`). Az odds kétóránként frissül (`odds_refresh_minutes`), a 6 óra tehát két sikertelen frissítést enged.
- Új beállítás migrációval kerül be, alsó és felső határral.
- **Új funkció kapcsolója:** `tester_mode = true`, 0–2 közötti érték, kezdetben 0. A 2 jelentése: csak a tesztelőknek (`docs/core_logic/admin.md`). Az `app_setting()` és a `get_app_settings()` ezt a hívó szerint 1-re vagy 0-ra fordítja, ezért a kódban továbbra is `= 1` a feltétel. Ütemezett feladatban és Edge Functionben az értéke 1; ami ott játékosnak ad valamit, az a `setting_on_for(kulcs, játékos)`, ami mindenkinek közös, az a `setting_on_for_all(kulcs)` függvényt kérdezze. Ha a funkció más játékosoknál is látszik, ne kapjon ilyen állást.

## 🧪 Tesztek
- `supabase/sql_checks/app_settings_checks.sql`
- `supabase/sql_checks/tester_mode_checks.sql`
- `app/test/integration/wallet_integration_test.dart`
