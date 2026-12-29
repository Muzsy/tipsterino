import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';

import '../domain/leaderboard.dart';

extension LeaderboardLabels on AppLocalizations {
  String leaderboardScore(LeaderboardEntry entry) =>
      '${entry.net > 0 ? '+' : ''}${number(entry.net)}';

  String? leaderboardHitRate(LeaderboardEntry entry) => switch (entry.hitRate) {
    final rate? => leaderboard_hit_rate(
      NumberFormat.percentPattern(localeName).format(rate),
    ),
    null => null,
  };
}

/// Opens who is behind [entry]. Not for guests.
void openLeaderboardProfile(
  BuildContext context,
  Leaderboard leaderboard,
  LeaderboardEntry entry,
) {
  if (leaderboard.isMe(entry)) {
    context.go('/profile');
  } else {
    context.pushNamed(
      'userProfile',
      pathParameters: {'userId': entry.profile.id},
    );
  }
}
