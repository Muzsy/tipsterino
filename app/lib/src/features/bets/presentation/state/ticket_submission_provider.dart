import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/home/presentation/state/home_providers.dart';
import 'package:tipsterino/src/features/tasks/presentation/state/tasks_providers.dart';
import 'package:tipsterino/src/features/wallet/wallet.dart';

import '../../domain/bet_slip.dart';
import '../../domain/submit_result.dart';
import 'bet_slip_provider.dart';
import 'tickets_providers.dart';

enum SubmissionPhase {
  idle,
  sending,

  /// The connection broke, and the same request is being repeated.
  checking,
}

class TicketSubmissionState {
  const TicketSubmissionState({
    this.phase = SubmissionPhase.idle,
    this.refusal,
    this.refusedSlip,
  });

  final SubmissionPhase phase;

  /// The last refusal, and the slip it was about.
  final SubmitRefused? refusal;
  final BetSlip? refusedSlip;

  bool get isBusy => phase != SubmissionPhase.idle;

  /// The refusal, as long as the user has not changed what was refused.
  SubmitRefused? refusalOf(BetSlip slip) =>
      identical(slip.picks, refusedSlip?.picks) &&
          slip.stake == refusedSlip?.stake
      ? refusal
      : null;

  /// What the server found wrong with a tip of the slip.
  TipProblem? problemOf(BetSlip slip, int fixtureId) {
    final refusal = this.refusal;
    if (refusal is! TipsUnavailable) return null;
    return identical(slip.picks[fixtureId], refusedSlip?.picks[fixtureId])
        ? refusal.problems[fixtureId]
        : null;
  }
}

/// Waits before the repeated requests when the answer is lost.
final submissionRetryDelaysProvider = Provider<List<Duration>>(
  (_) => const [Duration(seconds: 1), Duration(seconds: 3)],
);

/// Sends the slip. Not disposed with the screen, so a running submission still
/// empties the slip when the user has left.
class TicketSubmissionNotifier extends Notifier<TicketSubmissionState> {
  @override
  TicketSubmissionState build() => const TicketSubmissionState();

  /// Returns the id of the ticket, or null when there is none (yet): the state
  /// has the refusal, or the slip stays locked while the outcome is unknown.
  Future<String?> submit() async {
    final repository = ref.read(ticketsRepositoryProvider);
    if (repository == null || state.isBusy) return null;

    final slipNotifier = ref.read(betSlipProvider.notifier);
    // A slip that is still locked was sent earlier, so this is a repeat.
    state = TicketSubmissionState(
      phase: ref.read(betSlipProvider).isLocked
          ? SubmissionPhase.checking
          : SubmissionPhase.sending,
    );
    final slip = await slipNotifier.lockForSubmission();

    SubmitResult? result;
    final delays = ref.read(submissionRetryDelaysProvider);
    for (var attempt = 0; result == null; attempt++) {
      try {
        result = await repository.submit(slip);
      } catch (error) {
        debugPrint('Submitting the ticket got no answer: $error');
        if (attempt == delays.length) break;
        state = const TicketSubmissionState(phase: SubmissionPhase.checking);
        await Future<void>.delayed(delays[attempt]);
      }
    }

    // Signing out meanwhile has deleted the slip, so the answer is not needed.
    final isCurrent =
        ref.read(betSlipProvider).pendingRequestId == slip.pendingRequestId;
    if (!isCurrent || result == null) {
      state = const TicketSubmissionState();
      return null;
    }

    switch (result) {
      case SubmitAccepted(:final ticketId):
        await slipNotifier.clear();
        state = const TicketSubmissionState();
        ref
          ..invalidate(walletBalanceProvider)
          ..invalidate(ticketListProvider(false))
          // The page that shows these stays alive, and does not load again when
          // the user is back within seconds.
          ..invalidate(homeOpenTicketsProvider)
          ..invalidate(taskBoardProvider);
        return ticketId;
      case final SubmitRefused refusal:
        slipNotifier.unlock();
        state = TicketSubmissionState(refusal: refusal, refusedSlip: slip);
        if (refusal is InsufficientBalance) {
          ref.invalidate(walletBalanceProvider);
        }
        if (refusal is StakeOutOfRange || refusal is TooManyTips) {
          ref.invalidate(appSettingsProvider);
        }
        return null;
    }
  }
}

final ticketSubmissionProvider =
    NotifierProvider<TicketSubmissionNotifier, TicketSubmissionState>(
      TicketSubmissionNotifier.new,
    );
