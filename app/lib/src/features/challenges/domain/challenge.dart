import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/gifts/domain/gift.dart';
import 'package:tipsterino/src/features/match_questions/domain/match_question.dart';
import 'package:tipsterino/src/features/shop/domain/shop.dart';

/// The names are what the server sends.
enum ChallengeStatus {
  invited,
  accepted,
  finished,
  declined,
  expired,

  /// Added on the server after this app version was released.
  unknown,
}

enum ChallengeResult { won, lost, draw }

/// Tips by the id of the match.
typedef ChallengeTips = Map<int, BetOutcome>;

/// A challenge of two friends as the user sees it. See
/// docs/core_logic/challenges.md.
class Challenge {
  const Challenge({
    required this.id,
    required this.status,
    required this.isChallenger,
    required this.closesAt,
    required this.closedAt,
    required this.opponent,
    required this.result,
    required this.myPoints,
    required this.theirPoints,
    required this.record,
    required this.matches,
    required this.questions,
    this.style,
    this.giftCelebration,
  });

  factory Challenge.fromMap(Map<String, dynamic> map) {
    final record = map['record'] as Map<String, dynamic>;
    final result = map['result'] as String?;
    return Challenge(
      id: map['id'] as String,
      status: ChallengeStatus.values.firstWhere(
        (status) => status.name == map['status'],
        orElse: () => ChallengeStatus.unknown,
      ),
      isChallenger: map['is_challenger'] as bool,
      closesAt: DateTime.parse(map['closes_at'] as String),
      closedAt: DateTime.tryParse(map['closed_at'] as String? ?? ''),
      opponent: FriendProfile.fromMap(map['opponent'] as Map<String, dynamic>),
      result: result == null ? null : ChallengeResult.values.byName(result),
      myPoints: (map['my_points'] as num).toDouble(),
      theirPoints: (map['their_points'] as num).toDouble(),
      record: (
        won: record['won'] as int,
        draw: record['draw'] as int,
        lost: record['lost'] as int,
      ),
      matches: [
        for (final match in map['matches'] as List<dynamic>)
          ChallengeMatch.fromMap(match as Map<String, dynamic>),
      ],
      questions: MatchQuestion.listFrom(map['questions'] as List<dynamic>?),
      giftCelebration: Gift.tryParse(map['gift_celebration']),
      style: switch (map['style']) {
        final Map<String, dynamic> style => ChallengeStyle.fromMap(style),
        _ => null,
      },
    );
  }

  final String id;
  final ChallengeStatus status;
  final bool isChallenger;

  /// Tips can be given and changed until then.
  final DateTime closesAt;

  /// When it ended in any way. Null for an open one.
  final DateTime? closedAt;
  final FriendProfile opponent;

  /// Null until the challenge is finished.
  final ChallengeResult? result;
  final double myPoints;
  final double theirPoints;

  /// Finished challenges of the two users against each other.
  final ({int won, int draw, int lost}) record;
  final List<ChallengeMatch> matches;
  final List<MatchQuestion> questions;

  /// Null in a list, and while the shop is switched off.
  final ChallengeStyle? style;

  /// The scene that the winner got as a monthly gift.
  final Gift? giftCelebration;

  bool canTipAt(DateTime now) =>
      (status == ChallengeStatus.invited ||
          status == ChallengeStatus.accepted) &&
      now.isBefore(closesAt);

  /// Whether the user was challenged and has not answered yet.
  bool needsAnswerAt(DateTime now) =>
      status == ChallengeStatus.invited && !isChallenger && canTipAt(now);
}

class ChallengeMatch {
  const ChallengeMatch({
    required this.fixtureId,
    required this.leagueName,
    required this.homeTeam,
    required this.awayTeam,
    required this.kickoffAt,
    required this.homeGoals,
    required this.awayGoals,
    required this.odds,
    required this.isDecided,
    required this.result,
    required this.myOutcome,
    required this.theirOutcome,
  });

  factory ChallengeMatch.fromMap(Map<String, dynamic> map) {
    BetOutcome? outcome(String key) =>
        BetOutcome.values.where((value) => value.name == map[key]).firstOrNull;
    return ChallengeMatch(
      fixtureId: map['fixture_id'] as int,
      leagueName: map['league_name'] as String,
      homeTeam: map['home_team'] as String,
      awayTeam: map['away_team'] as String,
      kickoffAt: DateTime.parse(map['kickoff_at'] as String),
      homeGoals: map['home_goals'] as int?,
      awayGoals: map['away_goals'] as int?,
      odds: {
        for (final value in BetOutcome.values)
          value: (map['odds_${value.name}'] as num).toDouble(),
      },
      isDecided: map['result'] != null,
      result: outcome('result'),
      myOutcome: outcome('my_outcome'),
      theirOutcome: outcome('their_outcome'),
    );
  }

  final int fixtureId;
  final String leagueName;
  final String homeTeam;
  final String awayTeam;
  final DateTime kickoffAt;
  final int? homeGoals;
  final int? awayGoals;

  /// Fixed when the challenge was created.
  final Map<BetOutcome, double> odds;
  final bool isDecided;

  /// Null for a void match too, which is worth nothing for either side.
  final BetOutcome? result;
  final BetOutcome? myOutcome;

  /// Null until the kickoff.
  final BetOutcome? theirOutcome;

  bool get isVoid => isDecided && result == null;

  double pointsFor(BetOutcome outcome) =>
      outcome == result ? odds[outcome]! : 0;
}

/// What the server answered to a challenge or to tips.
sealed class ChallengeAnswer {
  const ChallengeAnswer();

  factory ChallengeAnswer.fromMap(Map<String, dynamic> map) =>
      map['status'] == 'rejected'
      ? ChallengeRefused(
          map['reason'] as String,
          min: map['min'] as int?,
          max: map['max'] as int?,
          limit: map['limit'] as int?,
        )
      : ChallengeSaved(
          Challenge.fromMap(map['challenge'] as Map<String, dynamic>),
        );
}

class ChallengeSaved extends ChallengeAnswer {
  const ChallengeSaved(this.challenge);

  final Challenge challenge;
}

class ChallengeRefused extends ChallengeAnswer {
  const ChallengeRefused(this.reason, {this.min, this.max, this.limit});

  /// Code of the server, see docs/core_logic/challenges.md.
  final String reason;
  final int? min;
  final int? max;
  final int? limit;
}
