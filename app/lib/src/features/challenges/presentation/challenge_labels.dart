import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';

import '../domain/challenge.dart';

extension ChallengeLabels on AppLocalizations {
  /// A finished one names the opponent, so nothing else has to.
  String challengeStatus(Challenge challenge, DateTime now) {
    final name = challenge.opponent.nickname;
    return switch (challenge.status) {
      ChallengeStatus.invited =>
        !challenge.canTipAt(now)
            ? challenges_status_expired
            : challenge.isChallenger
            ? challenges_status_invited(name)
            : challenges_status_invited_me(name),
      ChallengeStatus.accepted =>
        challenge.canTipAt(now)
            ? challenges_status_ready
            : challenges_status_running,
      ChallengeStatus.finished => switch (challenge.result) {
        ChallengeResult.won => challenges_result_won(name),
        ChallengeResult.lost => challenges_result_lost(name),
        ChallengeResult.draw || null => challenges_result_draw(name),
      },
      ChallengeStatus.declined => challenges_status_declined,
      ChallengeStatus.expired => challenges_status_expired,
      ChallengeStatus.unknown => ticket_status_unknown,
    };
  }

  String challengeScore(Challenge challenge) =>
      challenges_score(odds(challenge.myPoints), odds(challenge.theirPoints));

  String challengeRefusal(ChallengeRefused refusal) => switch (refusal) {
    ChallengeRefused(reason: 'wrong_match_count', :final min?, :final max?) =>
      challenges_error_count(min, max),
    ChallengeRefused(reason: 'too_many_challenges', :final limit?) =>
      challenges_error_limit(limit),
    ChallengeRefused(reason: 'declined_today') =>
      challenges_error_declined_today,
    ChallengeRefused(reason: 'not_friends') => challenges_error_not_friends,
    ChallengeRefused(reason: 'matches_unavailable') =>
      challenges_error_unavailable,
    ChallengeRefused(reason: 'not_found') => challenges_not_found,
    ChallengeRefused(reason: 'not_open' || 'closed') => challenges_error_over,
    _ => challenges_error_generic,
  };
}
