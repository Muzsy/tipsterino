import 'bet_pick.dart';

enum TicketStatus {
  open,
  won,
  lost,
  refunded,

  /// Added on the server after this app version was released.
  unknown,
}

enum TipStatus {
  open,
  won,
  lost,

  /// Counts with odds of 1.00.
  voided('void'),
  unknown;

  const TipStatus([this._code]);

  final String? _code;
  String get code => _code ?? name;
}

/// A submitted ticket. Void tips count with odds of 1.00, so [totalOdds] and
/// [potentialPayout] can drop while it is open. A settled ticket is final.
class Ticket {
  const Ticket({
    required this.id,
    required this.status,
    required this.stake,
    required this.totalOdds,
    required this.potentialPayout,
    required this.createdAt,
    required this.nextKickoffAt,
    required this.tips,
    this.payout,
    this.settledAt,
  });

  factory Ticket.fromMap(Map<String, dynamic> map) {
    final settledAt = map['settled_at'] as String?;
    return Ticket(
      id: map['id'] as String,
      status: TicketStatus.values.firstWhere(
        (status) => status.name == map['status'],
        orElse: () => TicketStatus.unknown,
      ),
      stake: map['stake'] as int,
      totalOdds: (map['total_odds'] as num).toDouble(),
      potentialPayout: map['potential_payout'] as int,
      payout: map['payout'] as int?,
      createdAt: DateTime.parse(map['created_at'] as String),
      settledAt: settledAt == null ? null : DateTime.parse(settledAt),
      nextKickoffAt: DateTime.parse(map['next_kickoff_at'] as String),
      tips: [
        for (final tip in map['tips'] as List<dynamic>)
          TicketTip.fromMap(tip as Map<String, dynamic>),
      ],
    );
  }

  final String id;
  final TicketStatus status;
  final int stake;
  final double totalOdds;
  final int potentialPayout;

  /// Credited amount, null while the ticket is open.
  final int? payout;
  final DateTime createdAt;
  final DateTime? settledAt;

  /// The earliest kickoff among the undecided tips.
  final DateTime nextKickoffAt;
  final List<TicketTip> tips;
}

class TicketTip {
  const TicketTip({
    required this.fixtureId,
    required this.leagueName,
    required this.homeTeam,
    required this.awayTeam,
    required this.kickoffAt,
    required this.outcome,
    required this.odds,
    required this.status,
    this.homeGoals,
    this.awayGoals,
  });

  factory TicketTip.fromMap(Map<String, dynamic> map) => TicketTip(
    fixtureId: map['fixture_id'] as int,
    leagueName: map['league_name'] as String,
    homeTeam: map['home_team'] as String,
    awayTeam: map['away_team'] as String,
    kickoffAt: DateTime.parse(map['kickoff_at'] as String),
    outcome: BetOutcome.values.asNameMap()[map['outcome']],
    odds: (map['odds'] as num).toDouble(),
    status: TipStatus.values.firstWhere(
      (status) => status.code == map['status'],
      orElse: () => TipStatus.unknown,
    ),
    homeGoals: map['home_goals'] as int?,
    awayGoals: map['away_goals'] as int?,
  );

  final int fixtureId;
  final String leagueName;
  final String homeTeam;
  final String awayTeam;
  final DateTime kickoffAt;

  /// Null for a kind of tip that only a newer version of the app knows.
  final BetOutcome? outcome;
  final double odds;
  final TipStatus status;

  /// Result of regular time, null until the match is over.
  final int? homeGoals;
  final int? awayGoals;
}
