/// The names are the codes of the server.
enum ShirtPattern {
  plain,
  stripes,
  hoops,
  halves,
  sash,
  checks,
  chevron,
  band,
  lightning,
  rays,

  // Only on the ready shirts, over the sleeves too.
  tiger(isReadyMade: true),
  retro(isReadyMade: true),
  flames(isReadyMade: true),
  galaxy(isReadyMade: true),
  ice(isReadyMade: true),
  nineties(isReadyMade: true),
  ducky(isReadyMade: true),
  melon(isReadyMade: true),
  neon(isReadyMade: true),
  knit(isReadyMade: true),
  harlequin(isReadyMade: true),
  gold(isReadyMade: true),
  bones(isReadyMade: true),

  /// Of the first players. It has OG on it instead of a number.
  og(isReadyMade: true);

  const ShirtPattern({this.isReadyMade = false});

  final bool isReadyMade;

  /// What the designer offers.
  static final designable = [
    for (final pattern in values)
      if (!pattern.isReadyMade) pattern,
  ];
}

/// The names are the codes of the server.
enum ShirtColor {
  red,
  burgundy,
  orange,
  yellow,
  green,
  teal,
  sky,
  blue,
  purple,
  pink,
  white,
  black,
}

/// The parts of a shirt that have a colour of their own.
enum ShirtPart { main, pattern, sleeves }

/// The football shirt of a user, designed or ready.
class Shirt {
  const Shirt({
    required this.pattern,
    required this.main,
    required this.second,
    required this.sleeves,
    required this.number,
  });

  /// What the designer starts with.
  static const initial = Shirt(
    pattern: ShirtPattern.sash,
    main: ShirtColor.blue,
    second: ShirtColor.yellow,
    sleeves: ShirtColor.white,
    number: 10,
  );

  static const maxNumber = 99;

  final ShirtPattern pattern;
  final ShirtColor main;

  /// Of the pattern.
  final ShirtColor second;

  /// Of the sleeves and the collar.
  final ShirtColor sleeves;

  /// From 1 to [maxNumber].
  final int number;

  /// Null when a newer server knows more than this app.
  static Shirt? tryParse(Map<String, dynamic> map) {
    if (map['product'] case final code?) {
      return ReadyShirt.tryParse(
        code,
      )?.shirt.copyWith(number: map['number'] as int?);
    }
    final pattern = ShirtPattern.values.asNameMap()[map['pattern']];
    final colors = ShirtColor.values.asNameMap();
    final main = colors[map['main']];
    final second = colors[map['second']];
    final sleeves = colors[map['sleeves']];
    if (pattern == null || main == null || second == null || sleeves == null) {
      return null;
    }
    return Shirt(
      pattern: pattern,
      main: main,
      second: second,
      sleeves: sleeves,
      number: map['number'] as int,
    );
  }

  ShirtColor colorOf(ShirtPart part) => switch (part) {
    ShirtPart.main => main,
    ShirtPart.pattern => second,
    ShirtPart.sleeves => sleeves,
  };

  Shirt copyWith({ShirtPattern? pattern, int? number}) => Shirt(
    pattern: pattern ?? this.pattern,
    main: main,
    second: second,
    sleeves: sleeves,
    number: number ?? this.number,
  );

  Shirt paint(ShirtPart part, ShirtColor color) => Shirt(
    pattern: pattern,
    main: part == ShirtPart.main ? color : main,
    second: part == ShirtPart.pattern ? color : second,
    sleeves: part == ShirtPart.sleeves ? color : sleeves,
    number: number,
  );

  @override
  bool operator ==(Object other) =>
      other is Shirt &&
      other.pattern == pattern &&
      other.main == main &&
      other.second == second &&
      other.sleeves == sleeves &&
      other.number == number;

  @override
  int get hashCode => Object.hash(pattern, main, second, sleeves, number);
}

/// The shirts that are not designed. Their colours cannot be changed.
enum ReadyShirt {
  tiger(
    'shirt_tiger',
    Shirt(
      pattern: ShirtPattern.tiger,
      main: ShirtColor.orange,
      second: ShirtColor.black,
      sleeves: ShirtColor.black,
      number: 9,
    ),
  ),
  retro(
    'shirt_retro',
    Shirt(
      pattern: ShirtPattern.retro,
      main: ShirtColor.white,
      second: ShirtColor.orange,
      sleeves: ShirtColor.burgundy,
      number: 10,
    ),
  ),
  flames(
    'shirt_flames',
    Shirt(
      pattern: ShirtPattern.flames,
      main: ShirtColor.black,
      second: ShirtColor.burgundy,
      sleeves: ShirtColor.red,
      number: 7,
    ),
  ),
  galaxy(
    'shirt_galaxy',
    Shirt(
      pattern: ShirtPattern.galaxy,
      main: ShirtColor.purple,
      second: ShirtColor.black,
      sleeves: ShirtColor.pink,
      number: 42,
    ),
  ),
  ice(
    'shirt_ice',
    Shirt(
      pattern: ShirtPattern.ice,
      main: ShirtColor.sky,
      second: ShirtColor.white,
      sleeves: ShirtColor.blue,
      number: 11,
    ),
  ),
  nineties(
    'shirt_nineties',
    Shirt(
      pattern: ShirtPattern.nineties,
      main: ShirtColor.purple,
      second: ShirtColor.teal,
      sleeves: ShirtColor.yellow,
      number: 1,
    ),
  ),

  ducky(
    'shirt_ducky',
    Shirt(
      pattern: ShirtPattern.ducky,
      main: ShirtColor.sky,
      second: ShirtColor.blue,
      sleeves: ShirtColor.yellow,
      number: 2,
    ),
  ),
  melon(
    'shirt_melon',
    Shirt(
      pattern: ShirtPattern.melon,
      main: ShirtColor.red,
      second: ShirtColor.green,
      sleeves: ShirtColor.green,
      number: 5,
    ),
  ),
  neon(
    'shirt_neon',
    Shirt(
      pattern: ShirtPattern.neon,
      main: ShirtColor.purple,
      second: ShirtColor.pink,
      sleeves: ShirtColor.teal,
      number: 84,
    ),
  ),
  knit(
    'shirt_knit',
    Shirt(
      pattern: ShirtPattern.knit,
      main: ShirtColor.red,
      second: ShirtColor.blue,
      sleeves: ShirtColor.blue,
      number: 24,
    ),
  ),
  harlequin(
    'shirt_harlequin',
    Shirt(
      pattern: ShirtPattern.harlequin,
      main: ShirtColor.purple,
      second: ShirtColor.yellow,
      sleeves: ShirtColor.teal,
      number: 8,
    ),
  ),
  gold(
    'shirt_gold',
    Shirt(
      pattern: ShirtPattern.gold,
      main: ShirtColor.burgundy,
      second: ShirtColor.orange,
      sleeves: ShirtColor.yellow,
      number: 1,
    ),
  ),
  bones(
    'shirt_bones',
    Shirt(
      pattern: ShirtPattern.bones,
      main: ShirtColor.black,
      second: ShirtColor.purple,
      sleeves: ShirtColor.orange,
      number: 13,
    ),
  ),

  /// Not sold: of the first players.
  og(
    'shirt_og',
    Shirt(
      pattern: ShirtPattern.og,
      main: ShirtColor.burgundy,
      second: ShirtColor.burgundy,
      sleeves: ShirtColor.burgundy,
      number: 1,
    ),
  );

  const ReadyShirt(this.code, this.shirt);

  /// Of the product on the server.
  final String code;

  /// With the number of somebody who has not chosen one.
  final Shirt shirt;

  /// Null for one that this version cannot draw.
  static ReadyShirt? tryParse(Object? code) =>
      values.where((ready) => ready.code == code).firstOrNull;
}

/// The own design of the user, null when there is none, and whether it may be
/// changed; the ready shirts that the user has; and what is worn: [ownShirtCode],
/// the code of a [ReadyShirt], or null.
typedef MyShirt = ({
  Shirt? shirt,
  bool canDesign,
  List<ReadyShirt> ready,
  String? worn,
});

/// Of the own design, where a [ReadyShirt] has the code of its product.
const ownShirtCode = 'own';
