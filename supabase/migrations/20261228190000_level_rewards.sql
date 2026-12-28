-- A frame and a title for reaching certain levels. Both follow from the level, so
-- the app draws them and nothing new is stored. See docs/core_logic/xp_and_tasks.md.
insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('level_rewards_enabled', 0, 0, 2,
   'Szintjutalmak: profilkeret és cím (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);
