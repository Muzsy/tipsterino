enum GiftKind { avatar, celebration }

/// Every monthly gift this version of the app can draw. A newer server may have
/// others, which are left out.
enum Gift {
  polar(GiftKind.avatar),
  slide(GiftKind.celebration),
  panda(GiftKind.avatar),
  ducks(GiftKind.celebration),
  lion(GiftKind.avatar),
  seal(GiftKind.celebration),
  tiger(GiftKind.avatar);

  const Gift(this.kind);

  final GiftKind kind;

  /// The name on the server, and the `avatar_key` of who wears it.
  String get code => 'gift_$name';

  static Gift? tryParse(Object? code) =>
      values.where((gift) => gift.code == code).firstOrNull;

  static Gift? avatarOf(String? key) => switch (tryParse(key)) {
    final gift? when gift.kind == GiftKind.avatar => gift,
    _ => null,
  };
}

/// A gift as the user has it.
class MonthlyGift {
  const MonthlyGift({
    required this.gift,
    required this.month,
    this.isOwned = false,
    this.isNew = false,
    this.isUsed = false,
  });

  final Gift gift;

  /// The first day of its month.
  final DateTime month;
  final bool isOwned;

  /// Whether the user has not decided yet what to do with it.
  final bool isNew;

  /// Whether others see it.
  final bool isUsed;
}

/// How long somebody has been a member. The months before a break count too.
enum ClubGrade {
  bronze,
  silver,
  gold;

  static ClubGrade of(int months) => switch (months) {
    >= 12 => gold,
    >= 6 => silver,
    _ => bronze,
  };
}

/// See docs/core_logic/gifts.md.
class MyGifts {
  const MyGifts({
    required this.gifts,
    this.clubMonths = 0,
    this.isMember = false,
    this.isBadgeHidden = false,
  });

  MyGifts.fromMap(Map<String, dynamic> map)
    : clubMonths = map['club_months'] as int,
      isMember = map['is_member'] as bool,
      isBadgeHidden = map['is_badge_hidden'] as bool,
      gifts = [
        for (final gift
            in (map['gifts'] as List<dynamic>).cast<Map<String, dynamic>>())
          if (Gift.tryParse(gift['code']) case final known?)
            MonthlyGift(
              gift: known,
              month: DateTime.parse(gift['month'] as String),
              isOwned: gift['is_owned'] as bool,
              isNew: gift['is_new'] as bool,
              isUsed: gift['is_used'] as bool,
            ),
      ];

  /// By month: what the user has, and the ones of this year.
  final List<MonthlyGift> gifts;
  final int clubMonths;
  final bool isMember;
  final bool isBadgeHidden;

  /// The latest one that waits for a decision.
  MonthlyGift? get waiting => gifts.where((gift) => gift.isNew).lastOrNull;
}
