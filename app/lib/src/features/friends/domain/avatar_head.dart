import 'package:tipsterino/src/features/gifts/domain/gift.dart';
import 'package:tipsterino/src/features/hats/hats.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';

/// Where a hat sits on the avatar [key] of [look]. Measured on the drawings, so a
/// redrawn avatar needs a new one. See docs/core_logic/shop.md
HatSeat hatSeatOf(AppLook look, String key) =>
    _gifts[Gift.avatarOf(key)] ??
    switch (look) {
      // Every one is a pin.
      AppLook.buttons when _seats[AppLook.stickers]!.containsKey(key) =>
        const HatSeat(49.5, 20, 59),
      _ => _seats[look]?[key] ?? HatSeat.round,
    };

const Map<AppLook, Map<String, HatSeat>> _seats = {
  AppLook.stickers: {
    'fox': HatSeat(50, 36, 56),
    'bear': HatSeat(50, 38, 56),
    'owl': HatSeat(50, 31, 60),
    'frog': HatSeat(50, 20, 62),
    'bunny': HatSeat(50, 41, 52),
    'cat': HatSeat(50, 34, 58),
  },
  AppLook.stands: {
    'fox': HatSeat(50, 39, 54, isBare: true),
    'bear': HatSeat(50, 39, 54, isBare: true),
    'owl': HatSeat(50, 39, 54, isBare: true),
    'frog': HatSeat(50, 39, 54),
    'bunny': HatSeat(50, 39, 54, isBare: true),
    'cat': HatSeat(50, 39, 54, isBare: true),
  },
  AppLook.comic: {
    'fox': HatSeat(50.5, 37, 56, isBare: true),
    'bear': HatSeat(50.5, 37, 56, isBare: true),
    'owl': HatSeat(50.5, 37, 56, isBare: true),
    'frog': HatSeat(50.5, 35, 58),
    'bunny': HatSeat(50.5, 34, 60),
    'cat': HatSeat(50.5, 37, 58, isBare: true),
  },
  AppLook.arcade: {
    'fox': HatSeat(50, 34, 62),
    'bear': HatSeat(50, 33, 60, isBare: true),
    'owl': HatSeat(50, 33, 60),
    'frog': HatSeat(50, 36, 64),
    'bunny': HatSeat(50, 48, 50, isBare: true),
    'cat': HatSeat(50, 35, 62),
  },
};

const _gifts = {
  Gift.polar: HatSeat(50, 33, 66, isBare: true),
  Gift.panda: HatSeat(50, 31, 64),
  Gift.lion: HatSeat(49.5, 32, 62, isBare: true),
  Gift.tiger: HatSeat(50, 33, 68, isBare: true),
};
