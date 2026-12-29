import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/gifts/domain/gift.dart';

import 'app_look.dart';

extension LookLabels on AppLocalizations {
  String lookName(AppLook look) => switch (look) {
    AppLook.stickers => look_stickers,
    AppLook.stands => look_stands,
    AppLook.buttons => look_buttons,
    AppLook.comic => look_comic,
    AppLook.arcade => look_arcade,
    AppLook.calm => look_calm,
  };

  /// What the avatar shows in [look]. Without a drawing it shows initials.
  String avatarName(AppLook look, String? key) => switch ((look, key)) {
    (AppLook.stickers, 'fox') => avatar_fox,
    (AppLook.stickers, 'bear') => avatar_bear,
    (AppLook.stickers, 'owl') => avatar_owl,
    (AppLook.stickers, 'frog') => avatar_frog,
    (AppLook.stickers, 'bunny') => avatar_bunny,
    (AppLook.stickers, 'cat') => avatar_cat,
    (AppLook.stands, 'fox') => avatar_fan_orange,
    (AppLook.stands, 'bear') => avatar_fan_blue,
    (AppLook.stands, 'owl') => avatar_fan_yellow,
    (AppLook.stands, 'frog') => avatar_fan_green,
    (AppLook.stands, 'bunny') => avatar_fan_pink,
    (AppLook.stands, 'cat') => avatar_fan_purple,
    (AppLook.buttons, 'fox') => avatar_buttons_fox,
    (AppLook.buttons, 'bear') => avatar_buttons_bear,
    (AppLook.buttons, 'owl') => avatar_buttons_owl,
    (AppLook.buttons, 'frog') => avatar_buttons_frog,
    (AppLook.buttons, 'bunny') => avatar_buttons_bunny,
    (AppLook.buttons, 'cat') => avatar_buttons_cat,
    (AppLook.comic, 'fox') => avatar_comic_fox,
    (AppLook.comic, 'bear') => avatar_comic_bear,
    (AppLook.comic, 'owl') => avatar_comic_owl,
    (AppLook.comic, 'frog') => avatar_comic_frog,
    (AppLook.comic, 'bunny') => avatar_comic_bunny,
    (AppLook.comic, 'cat') => avatar_comic_cat,
    (AppLook.arcade, 'fox') => avatar_arcade_fox,
    (AppLook.arcade, 'bear') => avatar_arcade_bear,
    (AppLook.arcade, 'owl') => avatar_arcade_owl,
    (AppLook.arcade, 'frog') => avatar_arcade_frog,
    (AppLook.arcade, 'bunny') => avatar_arcade_bunny,
    (AppLook.arcade, 'cat') => avatar_arcade_cat,
    (AppLook.calm, 'fox') => avatar_calm_fox,
    (AppLook.calm, 'bear') => avatar_calm_bear,
    (AppLook.calm, 'owl') => avatar_calm_owl,
    (AppLook.calm, 'frog') => avatar_calm_frog,
    (AppLook.calm, 'bunny') => avatar_calm_bunny,
    (AppLook.calm, 'cat') => avatar_calm_cat,
    _ => switch (Gift.avatarOf(key)) {
      final gift? => gift_name(gift.name),
      _ => avatar_monogram,
    },
  };
}
