import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/events/application/user_events_provider.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';

import '../../data/challenges_repository.dart';
import '../../domain/challenge.dart';

/// Null when Supabase is not configured or nobody is signed in.
final challengesRepositoryProvider = Provider<ChallengesRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseChallengesRepository(client);
});

/// The user's challenges: closed ones for true, open ones for false.
final challengesProvider = FutureProvider.autoDispose
    .family<List<Challenge>, bool>((ref, closed) async {
      ref.keepBetweenPages();
      return await ref
              .watch(challengesRepositoryProvider)
              ?.fetchAll(closed: closed) ??
          const [];
    });

/// How many of the closed or open challenges have something new.
final challengeNewsProvider = Provider.autoDispose.family<int, bool>((
  ref,
  closed,
) {
  final news = ref.watch(newsProvider).challengeIds;
  final challenges = ref.watch(challengesProvider(closed)).valueOrNull;
  return (challenges ?? const []).where((c) => news.contains(c.id)).length;
});

/// Whether only the closed challenges have something to show. Null until all
/// of it is loaded.
final startsOnClosedProvider = Provider.autoDispose<bool?>((ref) {
  final open = ref.watch(challengesProvider(false)).valueOrNull;
  final closed = ref.watch(challengesProvider(true));
  final events = ref.watch(unreadEventsProvider);
  final closedNews = ref.watch(challengeNewsProvider(true));
  if (open == null || !closed.hasValue || !events.hasValue) return null;
  return open.isEmpty && closedNews > 0;
});

/// Null when the user has no such challenge.
final challengeProvider = FutureProvider.autoDispose.family<Challenge?, String>(
  (ref, id) async => ref.watch(challengesRepositoryProvider)?.fetch(id),
);

/// Loads the limits of the day again with the challenges, and every hour: the
/// day of the server may start at another hour here.
void _followToday(Ref ref) {
  ref.watch(challengesProvider(false).future).ignore();
  ref.watch(
    clockProvider.select((now) => (now.valueOrNull ?? DateTime.now()).hour),
  );
}

/// How many challenges the user can still start today. Null while unknown: the
/// server checks it again.
final challengesLeftProvider = FutureProvider.autoDispose<int?>((ref) async {
  _followToday(ref);
  try {
    return await ref.watch(challengesRepositoryProvider)?.fetchLeft();
  } catch (error) {
    debugPrint('Loading the challenges left failed: $error');
    return null;
  }
});

/// The friends who cannot be challenged again today. Empty while unknown: the
/// server checks it again.
final declinedTodayProvider = FutureProvider.autoDispose<Set<String>>((
  ref,
) async {
  _followToday(ref);
  try {
    return await ref
            .watch(challengesRepositoryProvider)
            ?.fetchDeclinedToday() ??
        const {};
  } catch (error) {
    debugPrint('Loading who declined today failed: $error');
    return const {};
  }
});
