import 'package:tipsterino/l10n/app_localizations.dart';

extension LeagueLabels on AppLocalizations {
  /// Null for a country that only a newer server knows.
  String? country(String? code) {
    if (code == null) return null;
    final name = league_country(code.replaceAll('-', '_')).trim();
    return name.isEmpty ? null : name;
  }
}
