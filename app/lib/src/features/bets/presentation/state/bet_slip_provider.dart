import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/bet_pick.dart';

/// Picks on the unsubmitted bet slip, in the order they were added.
///
/// Keyed by fixture, so a match can never hold two picks.
class BetSlipNotifier extends Notifier<Map<int, BetPick>> {
  @override
  Map<int, BetPick> build() => const {};

  /// Adds the pick, replaces another outcome of the same match, or removes the
  /// pick when the same outcome is tapped again.
  void toggle(BetPick pick) {
    if (state[pick.fixtureId]?.outcome == pick.outcome) {
      state = {...state}..remove(pick.fixtureId);
    } else {
      state = {...state, pick.fixtureId: pick};
    }
  }

  void clear() => state = const {};
}

final betSlipProvider = NotifierProvider<BetSlipNotifier, Map<int, BetPick>>(
  BetSlipNotifier.new,
);
