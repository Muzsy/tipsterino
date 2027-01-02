import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/bet_slip_store.dart';
import '../../domain/bet_pick.dart';
import '../../domain/bet_slip.dart';

final betSlipStoreProvider = Provider<BetSlipStore>(
  (_) => const BetSlipStore(),
);

enum BetSlipChange {
  done,

  /// The slip already holds the most picks allowed.
  full,

  /// The slip was sent and its outcome is not known yet.
  locked,
}

/// The unsubmitted slip. It survives closing the app and signing in, and is
/// deleted when the user signs out.
class BetSlipNotifier extends Notifier<BetSlip> {
  /// Every change waits for this, so an early tap cannot overwrite the saved
  /// slip.
  late Future<void> _restored;

  @override
  BetSlip build() {
    ref.listen(currentUserIdProvider, (previous, next) {
      if (previous != null && next != previous) clear();
    });
    _restored = _restore();
    return const BetSlip();
  }

  Future<void> _restore() async {
    try {
      final saved = await ref.read(betSlipStoreProvider).load();
      if (saved.picks.isNotEmpty) state = saved;
    } catch (error) {
      debugPrint('Loading the bet slip failed: $error');
    }
  }

  /// Adds the pick, replaces another outcome of the same match, or removes the
  /// pick when the same outcome is tapped again.
  Future<BetSlipChange> toggle(BetPick pick, {int? maxPicks}) async {
    await _restored;
    if (state.isLocked) return BetSlipChange.locked;
    final current = state.picks[pick.fixtureId];
    if (current?.outcome == pick.outcome) return remove(pick.fixtureId);
    if (current == null && maxPicks != null && state.picks.length >= maxPicks) {
      return BetSlipChange.full;
    }
    _set(state.withPicks({...state.picks, pick.fixtureId: pick}));
    return BetSlipChange.done;
  }

  Future<BetSlipChange> remove(int fixtureId) async {
    await _restored;
    if (state.isLocked) return BetSlipChange.locked;
    _set(state.withPicks({...state.picks}..remove(fixtureId)));
    return BetSlipChange.done;
  }

  /// Merges [picks] into the slip, keeping any already-selected picks and
  /// respecting [maxPicks]. Returns [BetSlipChange.full] if at least one new
  /// pick did not fit.
  Future<BetSlipChange> addPicks(List<BetPick> picks, {int? maxPicks}) async {
    await _restored;
    if (state.isLocked) return BetSlipChange.locked;
    final next = {...state.picks};
    var overflowed = false;
    for (final pick in picks) {
      if (!next.containsKey(pick.fixtureId) &&
          maxPicks != null &&
          next.length >= maxPicks) {
        overflowed = true;
        continue;
      }
      next[pick.fixtureId] = pick;
    }
    _set(state.withPicks(next));
    return overflowed ? BetSlipChange.full : BetSlipChange.done;
  }

  Future<void> setStake(int? stake) async {
    await _restored;
    if (state.isLocked || state.stake == stake) return;
    _set(state.withStake(stake));
  }

  /// Takes over the odds the user approved, by fixture id.
  Future<void> acceptOdds(Map<int, double> odds) async {
    await _restored;
    if (state.isLocked) return;
    _set(
      state.withPicks({
        for (final MapEntry(key: id, value: pick) in state.picks.entries)
          id: odds.containsKey(id) ? pick.withOdds(odds[id]!) : pick,
      }),
    );
  }

  /// Locks the slip under a request id before it is sent. An id left over from
  /// an unanswered request is kept. The id is saved first, so the question can
  /// be repeated even if the app is closed meanwhile.
  Future<BetSlip> lockForSubmission() async {
    await _restored;
    if (!state.isLocked) {
      state = state.withPendingRequest(newRequestId());
      await _save(state);
    }
    return state;
  }

  /// Makes the slip editable again after a refusal.
  void unlock() => _set(state.withPendingRequest(null));

  Future<void> clear() async {
    await _restored;
    _set(const BetSlip());
  }

  void _set(BetSlip slip) {
    state = slip;
    _save(slip);
  }

  Future<void> _save(BetSlip slip) async {
    try {
      await ref.read(betSlipStoreProvider).save(slip);
    } catch (error) {
      debugPrint('Saving the bet slip failed: $error');
    }
  }
}

final betSlipProvider = NotifierProvider<BetSlipNotifier, BetSlip>(
  BetSlipNotifier.new,
);
