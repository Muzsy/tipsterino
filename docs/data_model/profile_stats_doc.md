# Profiloldal és statisztika

- `get_profile(p_user_id)`: egy profil úgy, ahogy a hívó láthatja; paraméter nélkül a sajátja. Törölt vagy letiltott felhasználónál `null`. A rejtett statisztika el sem hagyja a szervert. A `level` (szint) ugyanazt a láthatóságot követi.
- `set_private_profile(p_private)`: privát profilnál a statisztikát és a helyezést csak a barátok látják.
- `profile_visibility`: adatonként tárolja, ki láthatja (`everyone`, `friends`, `only_me`). Sor nélkül az alapbeállítás él. A barátlistát, az egyenleget és a szelvényeket ma semmi nem adja ki másnak. A `tips` oszlop az egyes tippekről szól (`docs/core_logic/match_feed.md`).
- `ticket_stats(p_user_id)`: egy felhasználó statisztikájának egyetlen számítási helye, a kliens nem hívhatja. A ranglista nettó eredménye ugyanígy számol, de a visszatérített szelvényt nem veszi a darabszámba (`docs/core_logic/leaderboard.md`).

| Mező | Szabály |
| --- | --- |
| `settled` | minden lezárt szelvény, a visszatérített is |
| `won`, `lost` | nyert és vesztett szelvények |
| találati arány (az app számolja) | nyert / (nyert + vesztett) |
| `net` | kifizetések mínusz tétek; a bónusz nem része |
| `biggest_win` | a legnagyobb kifizetés nyert szelvényre |
| `streak` | nyert szelvények az utolsó vesztett óta; a visszatérített nem szakítja meg |

## Fordítási beállítások
A beállítások képernyő ÁSZF, adatkezelés és kapcsolat sora csak akkor látszik, ha a build megadja a címét: `--dart-define=TERMS_URL=...`, `PRIVACY_URL=...`, `CONTACT_EMAIL=...`.

## Ellenőrzés
`supabase/sql_checks/profile_stats_checks.sql`, `app/test/integration/profile_integration_test.dart`
