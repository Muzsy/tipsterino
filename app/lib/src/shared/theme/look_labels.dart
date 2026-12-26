import 'package:tipsterino/l10n/app_localizations.dart';

import 'app_look.dart';

extension LookLabels on AppLocalizations {
  String lookName(AppLook look) => switch (look) {
    AppLook.stickers => look_stickers,
    AppLook.stands => look_stands,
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
    _ => avatar_monogram,
  };
}
