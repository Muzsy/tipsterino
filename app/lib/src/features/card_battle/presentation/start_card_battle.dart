import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/domain/bet_slip.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

import '../domain/card_battle.dart';
import 'card_battle_labels.dart';
import 'state/card_battle_providers.dart';

/// Starts a game against [friend], or without one against the machine. When it cannot be
/// started it says why, and gives null.
Future<CardBattle?> startCardBattle(
  BuildContext context,
  WidgetRef ref, {
  FriendProfile? friend,
  int? leagueId,
  String? rematchOf,
}) async {
  final loc = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  CardBattleReply? reply;
  try {
    reply = await ref
        .read(cardBattleRepositoryProvider)
        ?.start(
          requestId: newRequestId(),
          friendId: friend?.id,
          leagueId: leagueId,
          rematchOf: rematchOf,
        );
  } catch (error) {
    debugPrint('Starting a card battle failed: $error');
  }
  if (!context.mounted) return null;
  ref
    ..invalidate(cardBattlesProvider)
    ..invalidate(cardBattleOptionsProvider);
  if (reply case CardBattleAccepted(:final battle?)) return battle;
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(
          reply is CardBattleRefused
              ? loc.cardRefusal(reply, friend?.nickname)
              : loc.unknown_error_try_again,
        ),
      ),
    );
  return null;
}
