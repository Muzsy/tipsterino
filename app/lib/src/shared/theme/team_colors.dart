import 'package:flutter/material.dart';

enum TeamPattern { plain, stripes, hoops, sleeves }

/// Colours of a club, only to recognise it at a glance. No crests, those belong
/// to the clubs.
@immutable
class TeamColors {
  const TeamColors(this.main, this.second, [this.pattern = TeamPattern.plain]);

  final Color main;
  final Color second;
  final TeamPattern pattern;

  /// For a club that is not listed.
  static const unknown = TeamColors(
    Color(0xFFB9C2CC),
    Color(0xFF8D99A6),
    TeamPattern.sleeves,
  );

  /// Finds the club by the name the match source gives, such as
  /// "Ferencvarosi TC". The longest listed name that a word of it starts wins.
  static TeamColors of(String team) => _cache.putIfAbsent(team, () {
    final name = ' ${_plainLetters(team)}';
    String? best;
    for (final key in _clubs.keys) {
      if (name.contains(' $key') && key.length > (best?.length ?? 0)) {
        best = key;
      }
    }
    return _clubs[best] ?? unknown;
  });

  static final _cache = <String, TeamColors>{};

  /// Calm background for the picture of the club on a [card]: a colour of the
  /// club that differs from the card. White only when there is no other.
  Color fieldOn(Color card) {
    final cardLight = card.computeLuminance() + 0.05;
    final visible = [main, second].where((color) {
      final ratio = (color.computeLuminance() + 0.05) / cardLight;
      return ratio >= 1.4 || ratio <= 1 / 1.4;
    });
    final color =
        visible.where((color) => color != _white).firstOrNull ??
        visible.firstOrNull ??
        main;
    return Color.lerp(card, color, 0.62)!;
  }
}

/// `#rrggbb`, for SVG source.
String svgColor(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

String _plainLetters(String text) {
  const from = 'áàâãäåçéèêëíìîïñóòôõöőøúùûüűý';
  const to = 'aaaaaaceeeeiiiinooooooouuuuuy';
  return text
      .toLowerCase()
      .split('')
      .map((letter) {
        final index = from.indexOf(letter);
        return index < 0 ? letter : to[index];
      })
      .join()
      .replaceAll(RegExp('[^a-z0-9]+'), ' ')
      .trim();
}

const _white = Color(0xFFFFFFFF);
const _black = Color(0xFF1B1B1B);
const _red = Color(0xFFD0202E);
const _darkRed = Color(0xFF8A1C31);
const _blue = Color(0xFF1F55C4);
const _navy = Color(0xFF15264F);
const _sky = Color(0xFF6CB7E8);
const _green = Color(0xFF16803F);
const _yellow = Color(0xFFFFD21F);
const _orange = Color(0xFFF27A1A);
const _purple = Color(0xFF5B2C86);

const _plain = TeamPattern.plain;
const _stripes = TeamPattern.stripes;
const _hoops = TeamPattern.hoops;
const _sleeves = TeamPattern.sleeves;

/// Keys are lower case, without accents. A club that is missing or changed its
/// colours only needs a line here.
const _clubs = {
  // NB I
  'ferencvaros': TeamColors(_green, _white, _hoops),
  'ujpest': TeamColors(_purple, _white),
  'mtk': TeamColors(_blue, _white),
  'debrecen': TeamColors(_red, _white),
  'paks': TeamColors(_white, _green, _stripes),
  'puskas': TeamColors(_blue, _yellow),
  'gyor': TeamColors(_green, _white),
  'zalaegerszeg': TeamColors(_blue, _white, _stripes),
  'diosgyor': TeamColors(_red, _white, _sleeves),
  'kecskemet': TeamColors(_purple, _white, _sleeves),
  'fehervar': TeamColors(_red, _blue, _sleeves),
  'nyiregyhaza': TeamColors(_red, _blue),
  'kisvarda': TeamColors(_red, _white),
  'kazincbarcika': TeamColors(_blue, _yellow, _sleeves),
  'honved': TeamColors(_red, _black, _stripes),
  'vasas': TeamColors(_red, _blue, _stripes),
  // Premier League
  'arsenal': TeamColors(_red, _white, _sleeves),
  'aston villa': TeamColors(_darkRed, _sky, _sleeves),
  'bournemouth': TeamColors(_red, _black, _stripes),
  'brentford': TeamColors(_red, _white, _stripes),
  'brighton': TeamColors(_blue, _white, _stripes),
  'burnley': TeamColors(_darkRed, _sky, _sleeves),
  'chelsea': TeamColors(_blue, _white),
  'coventry': TeamColors(_sky, _white),
  'crystal palace': TeamColors(_blue, _red, _stripes),
  'everton': TeamColors(_blue, _white, _sleeves),
  'fulham': TeamColors(_white, _black, _sleeves),
  'hull': TeamColors(_orange, _black, _stripes),
  'ipswich': TeamColors(_blue, _white, _sleeves),
  'leeds': TeamColors(_white, _blue),
  'leicester': TeamColors(_blue, _yellow),
  'liverpool': TeamColors(_red, _white),
  'manchester city': TeamColors(_sky, _white),
  'manchester united': TeamColors(_red, _black, _sleeves),
  'middlesbrough': TeamColors(_red, _white),
  'newcastle': TeamColors(_black, _white, _stripes),
  'nottingham': TeamColors(_red, _white),
  'southampton': TeamColors(_red, _white, _stripes),
  'sunderland': TeamColors(_red, _white, _stripes),
  'tottenham': TeamColors(_white, _navy, _sleeves),
  'west ham': TeamColors(_darkRed, _sky, _sleeves),
  'wolves': TeamColors(_orange, _black),
  // La Liga
  'alaves': TeamColors(_blue, _white, _stripes),
  'athletic': TeamColors(_red, _white, _stripes),
  'atletico madrid': TeamColors(_red, _white, _stripes),
  'barcelona': TeamColors(_blue, _darkRed, _stripes),
  'betis': TeamColors(_green, _white, _stripes),
  'celta': TeamColors(_sky, _white),
  'deportivo la coruna': TeamColors(_blue, _white, _stripes),
  'elche': TeamColors(_white, _green, _hoops),
  'espanyol': TeamColors(_blue, _white, _stripes),
  'getafe': TeamColors(_blue, _white),
  'girona': TeamColors(_red, _white, _stripes),
  'las palmas': TeamColors(_yellow, _blue),
  'leganes': TeamColors(_white, _blue, _stripes),
  'levante': TeamColors(_blue, _darkRed, _stripes),
  'malaga': TeamColors(_sky, _white, _stripes),
  'mallorca': TeamColors(_red, _black, _sleeves),
  'osasuna': TeamColors(_red, _navy, _sleeves),
  'oviedo': TeamColors(_blue, _white),
  'racing santander': TeamColors(_white, _green, _sleeves),
  'rayo': TeamColors(_white, _red, _sleeves),
  'real madrid': TeamColors(_white, _purple, _sleeves),
  'real sociedad': TeamColors(_blue, _white, _stripes),
  'sevilla': TeamColors(_white, _red, _sleeves),
  'valencia': TeamColors(_white, _black),
  'valladolid': TeamColors(_purple, _white, _stripes),
  'villarreal': TeamColors(_yellow, _yellow),
  // Serie A
  'atalanta': TeamColors(_blue, _black, _stripes),
  'bologna': TeamColors(_red, _navy, _stripes),
  'cagliari': TeamColors(_red, _navy, _sleeves),
  'como': TeamColors(_blue, _white),
  'cremonese': TeamColors(_red, Color(0xFF9AA0A6), _stripes),
  'empoli': TeamColors(_blue, _white),
  'fiorentina': TeamColors(_purple, _white),
  'frosinone': TeamColors(_yellow, _blue),
  'genoa': TeamColors(_red, _navy, _stripes),
  'verona': TeamColors(_navy, _yellow, _sleeves),
  'inter': TeamColors(_blue, _black, _stripes),
  'juventus': TeamColors(_white, _black, _stripes),
  'lazio': TeamColors(_sky, _white),
  'lecce': TeamColors(_yellow, _red, _stripes),
  'milan': TeamColors(_red, _black, _stripes),
  'monza': TeamColors(_red, _white),
  'napoli': TeamColors(_sky, _white),
  'palermo': TeamColors(Color(0xFFF2A5BE), _black),
  'parma': TeamColors(_white, _black, _sleeves),
  'pisa': TeamColors(_navy, _black, _stripes),
  'roma': TeamColors(_darkRed, _orange, _sleeves),
  'sassuolo': TeamColors(_green, _black, _stripes),
  'torino': TeamColors(_darkRed, _white),
  'udinese': TeamColors(_white, _black, _stripes),
  'venezia': TeamColors(_black, _orange, _sleeves),
  // Bundesliga
  'augsburg': TeamColors(_white, _green, _sleeves),
  'leverkusen': TeamColors(_red, _black, _stripes),
  'bayern': TeamColors(_red, _white),
  'dortmund': TeamColors(_yellow, _black, _sleeves),
  'borussia monchengladbach': TeamColors(_white, _green, _sleeves),
  'bochum': TeamColors(_blue, _white),
  'eintracht frankfurt': TeamColors(_black, _red, _sleeves),
  'elversberg': TeamColors(_white, _black, _sleeves),
  'freiburg': TeamColors(_red, _black),
  'hamburger': TeamColors(_white, _blue, _sleeves),
  'heidenheim': TeamColors(_red, _blue),
  'hoffenheim': TeamColors(_blue, _white),
  'koln': TeamColors(_white, _red),
  'mainz': TeamColors(_red, _white),
  'paderborn': TeamColors(_blue, _black),
  'leipzig': TeamColors(_white, _red, _sleeves),
  'schalke': TeamColors(_blue, _white),
  'st pauli': TeamColors(Color(0xFF5A3A28), _white),
  'stuttgart': TeamColors(_white, _red, _hoops),
  'union berlin': TeamColors(_red, _yellow),
  'werder': TeamColors(_green, _white),
  'wolfsburg': TeamColors(Color(0xFF5DB12F), _white),
  // Ligue 1
  'angers': TeamColors(_white, _black, _stripes),
  'auxerre': TeamColors(_white, _blue, _sleeves),
  'brest': TeamColors(_red, _white),
  'le havre': TeamColors(_sky, _navy, _sleeves),
  'le mans': TeamColors(_red, _yellow, _sleeves),
  'lens': TeamColors(_red, _yellow, _stripes),
  'lille': TeamColors(_red, _navy, _sleeves),
  'lorient': TeamColors(_orange, _black),
  'lyon': TeamColors(_white, _blue, _sleeves),
  'marseille': TeamColors(_white, _sky, _sleeves),
  'metz': TeamColors(_darkRed, _white),
  'monaco': TeamColors(_red, _white, _sleeves),
  'montpellier': TeamColors(_navy, _orange),
  'nantes': TeamColors(_yellow, _green),
  'nice': TeamColors(_red, _black, _stripes),
  'paris fc': TeamColors(_navy, _sky),
  'paris saint germain': TeamColors(_navy, _red, _sleeves),
  'psg': TeamColors(_navy, _red, _sleeves),
  'reims': TeamColors(_red, _white, _sleeves),
  'rennes': TeamColors(_red, _black, _sleeves),
  'saint etienne': TeamColors(_green, _white),
  'strasbourg': TeamColors(_blue, _white),
  'toulouse': TeamColors(_purple, _white),
  'troyes': TeamColors(_blue, _white),
  // Regulars of the Champions League from other countries
  'ajax': TeamColors(_white, _red, _plain),
  'aek athens': TeamColors(_yellow, _black),
  'benfica': TeamColors(_red, _white),
  'besiktas': TeamColors(_white, _black, _stripes),
  'bodo': TeamColors(_yellow, _black),
  'celtic': TeamColors(_white, _green, _hoops),
  'club brugge': TeamColors(_blue, _black, _stripes),
  'crvena zvezda': TeamColors(_red, _white, _stripes),
  'dinamo zagreb': TeamColors(_blue, _white),
  'fenerbahce': TeamColors(_yellow, _navy, _stripes),
  'feyenoord': TeamColors(_red, _white, _sleeves),
  'galatasaray': TeamColors(_yellow, _red, _sleeves),
  'kobenhavn': TeamColors(_white, _blue),
  'copenhagen': TeamColors(_white, _blue),
  'olympiakos': TeamColors(_red, _white, _stripes),
  'panathinaikos': TeamColors(_green, _white),
  'porto': TeamColors(_blue, _white, _stripes),
  'psv': TeamColors(_red, _white, _stripes),
  'qarabag': TeamColors(_black, _white),
  'rangers': TeamColors(_blue, _white),
  'red bull salzburg': TeamColors(_white, _red, _sleeves),
  'shakhtar': TeamColors(_orange, _black, _stripes),
  'slavia praha': TeamColors(_red, _white, _sleeves),
  'sparta praha': TeamColors(_darkRed, _white),
  'sporting': TeamColors(_green, _white, _hoops),
  'sturm graz': TeamColors(_black, _white),
  'young boys': TeamColors(_yellow, _black),
};
