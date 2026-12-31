import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/domain/bet_slip.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

import '../domain/more_less_game.dart';
import 'more_less_labels.dart';
import 'state/more_less_providers.dart';

/// Starts a game against [friends], or without them against the machine. When it
/// cannot be started it says why, and gives null.
Future<MoreLessGame?> startMoreLess(
  BuildContext context,
  WidgetRef ref, {
  List<FriendProfile> friends = const [],
  int? leagueId,
}) async {
  final loc = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  MoreLessReply? reply;
  try {
    reply = await ref
        .read(moreLessRepositoryProvider)
        ?.start(
          requestId: newRequestId(),
          friendIds: [for (final friend in friends) friend.id],
          leagueId: leagueId,
        );
  } catch (error) {
    debugPrint('Starting a game of more or less failed: $error');
  }
  if (!context.mounted) return null;
  ref
    ..invalidate(moreLessGamesProvider)
    ..invalidate(moreLessOptionsProvider);
  if (reply case MoreLessAccepted(:final game?)) return game;
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(
          reply is MoreLessRefused
              ? loc.moreLessRefusal(
                  reply,
                  nameOf: (id) => friends
                      .where((friend) => friend.id == id)
                      .firstOrNull
                      ?.nickname,
                )
              : loc.unknown_error_try_again,
        ),
      ),
    );
  return null;
}
