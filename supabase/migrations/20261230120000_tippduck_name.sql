-- A bolt pontjának neve TippDuck lett. Csak a kezelőfelületen látszó leírások változnak.
update public.app_settings as setting
   set description = named.description
  from (values
    ('shop_enabled', 'Bolt és TippDuck (0 = ki, 1 = be, 2 = csak a tesztelőknek)'),
    ('shop_game_points', 'TippDuck egy végigjátszott közös játékért'),
    ('shop_win_points', 'TippDuck ezen felül a győzelemért'),
    ('shop_challenges_per_week', 'TippDuck: ennyi kihívásért jár egy héten'),
    ('shop_same_friend_per_week', 'TippDuck: ebből ennyi lehet ugyanazzal a baráttal'),
    ('shop_machine_per_week', 'TippDuck: ennyi gép elleni játékért jár egy héten'),
    ('ticket_rescue_enabled', 'VAR: egy tippen elbukott szelvény mentése TippDuckért (0 = ki, 1 = be, 2 = csak a tesztelőknek); a bolt is kell hozzá'),
    ('ticket_rescue_price', 'VAR: ára TippDuckban')
  ) as named (key, description)
 where setting.key = named.key;
