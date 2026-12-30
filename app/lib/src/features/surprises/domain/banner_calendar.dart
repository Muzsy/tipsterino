/// Three pieces of text for the picture of the home screen.
class BannerWords {
  const BannerWords(this.pieces, {required this.isPlayers});

  final List<String> pieces;

  /// Three names; otherwise the pieces make up one sentence.
  final bool isPlayers;
}

/// Decides what is written in the picture of the home screen on a day. Worked
/// out from the date alone, so everybody who uses the same language sees the
/// same, years ahead. The texts come from the translations.
class BannerCalendar {
  BannerCalendar({
    required String names,
    required String players,
    required String sentences,
    required String days,
  }) : _names = BannerWords(names.split('|'), isPlayers: true),
       _jokes = [
         for (final line in players.split('\n'))
           BannerWords(line.split('|'), isPlayers: true),
         for (final line in sentences.split('\n'))
           BannerWords(line.split('|'), isPlayers: false),
       ],
       _days = {
         for (final line in days.split('\n'))
           line.substring(0, 5): BannerWords(
             line.substring(6).split('|'),
             isPlayers: false,
           ),
       };

  /// On the other days the picture is the way it always was, so that there is
  /// something to notice.
  static const jokesPerMonth = 10;

  final BannerWords _names;
  final List<BannerWords> _jokes;

  /// By month and day, such as `11-25`.
  final Map<String, BannerWords> _days;

  /// Null for a day without anything. Only the date of [day] counts.
  BannerWords? on(DateTime day) {
    if (_days[_key(day.month, day.day)] case final words?) return words;
    final month = day.year * 12 + day.month - 1;
    final dice = _Dice(month);
    final free = dice.shuffled([
      for (var d = 1; d <= DateTime.utc(day.year, day.month + 1, 0).day; d++)
        if (!_days.containsKey(_key(day.month, d))) d,
    ]);
    final names = 2 + dice.roll(2);
    if (free.take(names).contains(day.day)) return _names;
    final index = free.skip(names).take(jokesPerMonth).toList()..sort();
    final place = index.indexOf(day.day);
    if (place < 0) return null;
    // All of them come once before one comes again, in another order.
    final number = month * jokesPerMonth + place;
    final round = _Dice(number ~/ _jokes.length).shuffled(_jokes);
    return round[number % _jokes.length];
  }

  static String _key(int month, int day) =>
      '${'$month'.padLeft(2, '0')}-${'$day'.padLeft(2, '0')}';
}

/// Rolls the same on every device. `Random` does not promise that.
class _Dice {
  _Dice(int seed) : _state = seed * 7919 % _modulus + 1 {
    for (var i = 0; i < 5; i++) {
      roll(1);
    }
  }

  static const _modulus = 2147483647;

  int _state;

  int roll(int sides) {
    // Stays below what a browser can count exactly.
    _state = _state * 48271 % _modulus;
    return _state % sides;
  }

  List<T> shuffled<T>(List<T> items) {
    final result = [...items];
    for (var i = result.length - 1; i > 0; i--) {
      final other = roll(i + 1);
      final item = result[i];
      result[i] = result[other];
      result[other] = item;
    }
    return result;
  }
}
