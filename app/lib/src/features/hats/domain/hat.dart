/// A hat for the avatar, from the shop.
enum Hat {
  cap('hat_cap'),
  viking('hat_viking'),
  propeller('hat_propeller'),
  crown('hat_crown'),
  cowboy('hat_cowboy'),
  chef('hat_chef'),
  bobble('hat_bobble'),
  jester('hat_jester'),
  laurel('hat_laurel'),
  witch('hat_witch');

  const Hat(this.code);

  /// Of the product on the server.
  final String code;

  /// Null for one that this version cannot draw.
  static Hat? tryParse(Object? code) =>
      values.where((hat) => hat.code == code).firstOrNull;
}

/// The hats that the user has, and the one that is worn or null.
typedef MyHats = ({List<Hat> owned, Hat? worn});
