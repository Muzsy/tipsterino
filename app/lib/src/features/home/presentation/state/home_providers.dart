import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/bets/domain/ticket.dart';
import 'package:tipsterino/src/features/bets/presentation/state/tickets_providers.dart';
import 'package:tipsterino/src/features/events/application/user_events_provider.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';

/// Up to 3 open tickets, the one with the nearest kickoff first.
final homeOpenTicketsProvider = FutureProvider.autoDispose<List<Ticket>>(
  (ref) async =>
      await ref
          .watch(ticketsRepositoryProvider)
          ?.fetchPage(settled: false, limit: 3) ??
      const [],
);

/// The ticket that was settled last.
final homeLastSettledProvider = FutureProvider.autoDispose<Ticket?>(
  (ref) async =>
      (await ref
              .watch(ticketsRepositoryProvider)
              ?.fetchPage(settled: true, limit: 1))
          ?.firstOrNull,
);

final unreadEventCountProvider = FutureProvider.autoDispose<int>((ref) async {
  if (ref.watch(currentUserIdProvider) == null) return 0;
  return await ref.watch(userEventsRepositoryProvider)?.countUnread() ?? 0;
});

/// Whether the result is new enough for the home screen.
bool isRecentResult(Ticket ticket, DateTime now) {
  final settledAt = ticket.settledAt;
  return settledAt != null &&
      now.difference(settledAt) <= const Duration(days: 3);
}

/// The first 3 of today's matches that have not started yet.
List<Match> nextMatchesToday(List<Match> matches, DateTime now) {
  final today = DateUtils.dateOnly(now.toLocal());
  final left = [
    for (final match in matches)
      if (match.localDay == today && match.kickoffAt.isAfter(now)) match,
  ]..sort((a, b) => a.kickoffAt.compareTo(b.kickoffAt));
  return left.take(3).toList();
}
