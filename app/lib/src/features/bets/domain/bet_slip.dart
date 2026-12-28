import 'dart:math';

import 'bet_pick.dart';

/// The unsubmitted slip.
class BetSlip {
  const BetSlip({this.picks = const {}, this.stake, this.pendingRequestId});

  factory BetSlip.fromJson(Map<String, dynamic> json) {
    final picks = [
      for (final pick in json['picks'] as List<dynamic>)
        BetPick.fromJson(pick as Map<String, dynamic>),
    ];
    return BetSlip(
      picks: {for (final pick in picks) pick.fixtureId: pick},
      stake: json['stake'] as int?,
      pendingRequestId: json['pending_request_id'] as String?,
    );
  }

  /// In the order they were added. Keyed by fixture, so a match can never hold
  /// two picks.
  final Map<int, BetPick> picks;
  final int? stake;

  /// Set from sending the slip until the server's answer is known. Until then
  /// the slip must not change: repeating the same request is what finds out
  /// whether the ticket exists.
  final String? pendingRequestId;

  bool get isLocked => pendingRequestId != null;

  double get totalOdds =>
      picks.values.fold(1, (total, pick) => total * pick.odds);

  /// Expected winnings, rounded down like on the server. Counted with whole
  /// numbers, because `1.15 * 100` is below 115 as a double.
  int? payout({int? payoutMax}) {
    final stake = this.stake;
    if (stake == null || picks.isEmpty) return null;
    final (:odds, :unit) = _wholeOdds;
    final payout = BigInt.from(stake) * odds ~/ unit;
    if (payoutMax != null && payout > BigInt.from(payoutMax)) return payoutMax;
    return payout.toInt();
  }

  /// The lowest stake that wins at least 1 TippCoin after rounding down. The
  /// server refuses a lower one. Null without picks.
  int? get minWinningStake {
    final (:odds, :unit) = _wholeOdds;
    final profit = odds - unit;
    if (profit <= BigInt.zero) return null;
    return ((unit + profit - BigInt.one) ~/ profit).toInt();
  }

  /// The total odds as the fraction `odds / unit`.
  ({BigInt odds, BigInt unit}) get _wholeOdds => (
    odds: picks.values.fold(
      BigInt.one,
      (total, pick) => total * BigInt.from((pick.odds * 100).round()),
    ),
    unit: BigInt.from(100).pow(picks.length),
  );

  BetSlip withPicks(Map<int, BetPick> picks) =>
      BetSlip(picks: picks, stake: stake, pendingRequestId: pendingRequestId);

  BetSlip withStake(int? stake) =>
      BetSlip(picks: picks, stake: stake, pendingRequestId: pendingRequestId);

  BetSlip withPendingRequest(String? requestId) =>
      BetSlip(picks: picks, stake: stake, pendingRequestId: requestId);

  Map<String, dynamic> toJson() => {
    'picks': [for (final pick in picks.values) pick.toJson()],
    'stake': stake,
    'pending_request_id': pendingRequestId,
  };
}

/// Random (version 4) UUID.
String newRequestId() {
  final random = Random.secure();
  final bytes = [for (var i = 0; i < 16; i++) random.nextInt(256)];
  bytes[6] = bytes[6] & 0x0f | 0x40;
  bytes[8] = bytes[8] & 0x3f | 0x80;
  final hex = [
    for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0'),
  ].join();
  return [
    hex.substring(0, 8),
    hex.substring(8, 12),
    hex.substring(12, 16),
    hex.substring(16, 20),
    hex.substring(20),
  ].join('-');
}
