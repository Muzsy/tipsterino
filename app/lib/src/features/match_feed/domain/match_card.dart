import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

/// The names are what the server sends.
enum TipReaction {
  clap,
  sweat,
  fire,
  shock,

  // Given by levels.
  target,
  goal,
  gloves,
  party,
  crown,
  rocket,
  hundred,
  goat,
  trophy,
  unicorn;

  /// Those that everybody has.
  static const basic = [clap, sweat, fire, shock];
}

/// One match with the tips of the user's friends. See
/// docs/core_logic/match_feed.md.
class FeedCard {
  const FeedCard({
    required this.fixtureId,
    required this.leagueName,
    required this.homeTeam,
    required this.awayTeam,
    required this.kickoffAt,
    required this.bettingClosesAt,
    required this.isRevealed,
    required this.homeGoals,
    required this.awayGoals,
    required this.result,
    required this.odds,
    required this.myOutcomes,
    required this.myReactions,
    required this.friendCount,
    required this.friends,
    required this.community,
  });

  factory FeedCard.fromMap(Map<String, dynamic> map) {
    final community = map['community'] as Map<String, dynamic>?;
    return FeedCard(
      fixtureId: map['fixture_id'] as int,
      leagueName: map['league_name'] as String,
      homeTeam: map['home_team'] as String,
      awayTeam: map['away_team'] as String,
      kickoffAt: DateTime.parse(map['kickoff_at'] as String),
      bettingClosesAt: DateTime.parse(map['betting_closes_at'] as String),
      isRevealed: map['revealed'] as bool,
      homeGoals: map['home_goals'] as int?,
      awayGoals: map['away_goals'] as int?,
      result: _outcomes([map['result']]).firstOrNull,
      odds: {
        for (final outcome in BetOutcome.values)
          if (map['odds_${outcome.name}'] case final num odds)
            outcome: odds.toDouble(),
      },
      myOutcomes: _outcomes(map['my_outcomes'] as List<dynamic>),
      myReactions: _reactions(map['my_reactions']),
      friendCount: map['friend_count'] as int,
      friends: [
        for (final friend in map['friends'] as List<dynamic>)
          FriendTip.fromMap(friend as Map<String, dynamic>),
      ],
      community: community == null
          ? null
          : {
              for (final outcome in BetOutcome.values)
                outcome: (community[outcome.name] as num).toInt(),
            },
    );
  }

  final int fixtureId;
  final String leagueName;
  final String homeTeam;
  final String awayTeam;
  final DateTime kickoffAt;
  final DateTime bettingClosesAt;

  /// Whether the match has started, so that the tips can be seen.
  final bool isRevealed;

  /// Null until the end of the match.
  final int? homeGoals;
  final int? awayGoals;
  final BetOutcome? result;

  /// The last known odds; empty when there are none any more.
  final Map<BetOutcome, double> odds;

  /// More than one when the user tipped differently on several tickets.
  final Set<BetOutcome> myOutcomes;
  final Map<TipReaction, int> myReactions;

  /// Friends who tipped, also before the kickoff.
  final int friendCount;

  /// Empty until the kickoff.
  final List<FriendTip> friends;

  /// Per cent of all players by outcome. Only without friends, and null when
  /// too few of them tipped.
  final Map<BetOutcome, int>? community;
}

class FriendTip {
  const FriendTip({
    required this.profile,
    required this.outcomes,
    required this.reactions,
    required this.myReaction,
  });

  factory FriendTip.fromMap(Map<String, dynamic> map) => FriendTip(
    profile: FriendProfile.fromMap(map),
    outcomes: _outcomes(map['outcomes'] as List<dynamic>),
    reactions: _reactions(map['reactions']),
    myReaction: TipReaction.values.asNameMap()[map['my_reaction']],
  );

  final FriendProfile profile;
  final Set<BetOutcome> outcomes;
  final Map<TipReaction, int> reactions;
  final TipReaction? myReaction;
}

Set<BetOutcome> _outcomes(List<dynamic> names) => {
  for (final name in names) ?BetOutcome.values.asNameMap()[name],
};

/// Leaves out what was added on the server after this app version.
Map<TipReaction, int> _reactions(dynamic counts) => {
  for (final reaction in TipReaction.values)
    reaction: ?(counts as Map<String, dynamic>)[reaction.name] as int?,
};
