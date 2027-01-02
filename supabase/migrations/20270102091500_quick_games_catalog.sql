insert into public.app_settings (key, value, min_value, max_value, description, tester_mode)
values ('quick_games_catalog_enabled', 0, 0, 2,
        'Gyors játékok új előnézete és teljes listája (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);
