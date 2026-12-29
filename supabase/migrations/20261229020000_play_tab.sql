-- The games with others get their own place in the menu, instead of the
-- leaderboard, which moves there too. See docs/core_logic/play_tab.md.
insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('play_tab_enabled', 0, 0, 2,
   'Játék fül a menüben a Ranglista helyén (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);
