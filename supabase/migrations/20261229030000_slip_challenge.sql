-- A button on the bet slip that challenges a friend with the same tips.
-- See docs/core_logic/challenges.md.
insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('slip_challenge_enabled', 0, 0, 2,
   'Barát kihívása a szelvényről (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);
