import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/features/rewards/data/daily_bonus_rpc.dart';
import 'package:tipsterino/src/features/rewards/domain/daily_bonus_grant_result.dart';

class DailyBonusClaimState {
  const DailyBonusClaimState({
    this.isRunning = false,
    this.lastResult,
    this.cachedNextEligibleAt,
    this.lastError,
  });

  static const Object _undefined = Object();

  final bool isRunning;
  final DailyBonusGrantResult? lastResult;
  final DateTime? cachedNextEligibleAt;
  final Object? lastError;

  bool get isClaimedNow {
    final nextEligible = cachedNextEligibleAt;
    if (nextEligible == null) {
      return false;
    }
    final lastReason = lastResult?.reason;
    final hasClaimReason = lastReason == DailyBonusReason.granted ||
        lastReason == DailyBonusReason.alreadyClaimedToday;
    if (!hasClaimReason) {
      return false;
    }
    return nextEligible.toUtc().isAfter(DateTime.now().toUtc());
  }

  DailyBonusClaimState copyWith({
    bool? isRunning,
    DailyBonusGrantResult? lastResult,
    DateTime? cachedNextEligibleAt,
    Object? lastError = _undefined,
  }) {
    return DailyBonusClaimState(
      isRunning: isRunning ?? this.isRunning,
      lastResult: lastResult ?? this.lastResult,
      cachedNextEligibleAt: cachedNextEligibleAt ?? this.cachedNextEligibleAt,
      lastError: identical(lastError, _undefined) ? this.lastError : lastError,
    );
  }
}

class DailyBonusClaimNotifier extends StateNotifier<DailyBonusClaimState> {
  DailyBonusClaimNotifier(this._rpcCaller) : super(const DailyBonusClaimState());

  final DailyBonusRpcCaller _rpcCaller;

  /// Shows a bonus claimed earlier today as claimed. A failure is ignored: the
  /// button stays active and the server answers the claim.
  Future<void> loadStatus(DailyBonusStatusLoader loader) async {
    final DateTime? nextEligibleAt;
    try {
      nextEligibleAt = await loader();
    } catch (_) {
      return;
    }
    if (!mounted ||
        nextEligibleAt == null ||
        state.isRunning ||
        state.lastResult != null) {
      return;
    }
    state = state.copyWith(
      lastResult: DailyBonusGrantResult(
        granted: false,
        amount: 0,
        reason: DailyBonusReason.alreadyClaimedToday,
        nextEligibleAt: nextEligibleAt,
      ),
      cachedNextEligibleAt: nextEligibleAt,
    );
  }

  Future<DailyBonusGrantResult?> claim() async {
    if (state.isRunning) {
      return null;
    }

    state = state.copyWith(isRunning: true, lastError: null);

    try {
      final result = await _rpcCaller();
      if (!mounted) return result;
      final shouldCacheNextEligible = result.granted ||
          result.reason == DailyBonusReason.alreadyClaimedToday;
      state = state.copyWith(
        lastResult: result,
        cachedNextEligibleAt: shouldCacheNextEligible
            ? (result.nextEligibleAt ?? state.cachedNextEligibleAt)
            : state.cachedNextEligibleAt,
        isRunning: false,
        lastError: null,
      );
      return result;
    } catch (error) {
      if (!mounted) return null;
      state = state.copyWith(lastError: error, isRunning: false);
      return null;
    }
  }
}

final dailyBonusClaimProvider = StateNotifierProvider<DailyBonusClaimNotifier, DailyBonusClaimState>(
  // The status loader belongs to one user, so the state is rebuilt on sign-in.
  (ref) => DailyBonusClaimNotifier(ref.watch(dailyBonusRpcCallerProvider))
    ..loadStatus(ref.watch(dailyBonusStatusLoaderProvider)),
);
