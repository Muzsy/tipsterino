import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/domain/bet_slip.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

import '../domain/penalty_duel.dart';
import 'penalty_labels.dart';
import 'state/penalty_providers.dart';

/// Starts a duel against the machine, or live or [sent] against [friend]. When it
/// cannot be started it says why, and gives null.
Future<PenaltyDuel?> startPenalty(
  BuildContext context,
  WidgetRef ref, {
  FriendProfile? friend,
  ({List<PenaltyDirection> shots, List<PenaltyDirection> dives})? sent,
  String? requestId,
}) async {
  final loc = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  PenaltyAnswer? answer;
  try {
    answer = await ref
        .read(penaltyRepositoryProvider)
        ?.start(
          requestId: requestId ?? newRequestId(),
          friendId: friend?.id,
          shots: sent?.shots,
          dives: sent?.dives,
        );
  } catch (error) {
    debugPrint('Starting a penalty duel failed: $error');
  }
  if (!context.mounted) return null;
  ref
    ..invalidate(penaltyDuelsProvider)
    ..invalidate(penaltyOpponentsProvider);
  switch (answer) {
    case PenaltyAccepted(:final duel):
      return duel;
    case final PenaltyRefused refusal:
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(loc.penaltyRefusal(refusal, name: friend?.nickname)),
          ),
        );
    case null:
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(loc.unknown_error_try_again)));
  }
  return null;
}
