import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/match_feed_repository.dart';
import '../../domain/match_card.dart';

/// Null when Supabase is not configured or nobody is signed in.
final matchFeedRepositoryProvider = Provider<MatchFeedRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseMatchFeedRepository(client);
});

/// Whether the server has the feature switched on, for a signed-in user.
final isMatchFeedOnProvider = Provider.autoDispose<bool>(
  (ref) =>
      ref.watch(matchFeedRepositoryProvider) != null &&
      ref.watch(
        appSettingsProvider.select(
          (settings) => settings.valueOrNull?['feed_enabled'] == 1,
        ),
      ),
);

/// Matches with the tips of friends, the most interesting first.
final matchFeedProvider = FutureProvider.autoDispose<List<FeedCard>>((
  ref,
) async {
  ref.keepBetweenPages();
  return await ref.watch(matchFeedRepositoryProvider)?.fetchAll() ?? const [];
});

final tipsSharedProvider = FutureProvider.autoDispose<bool?>(
  (ref) async => ref.watch(matchFeedRepositoryProvider)?.fetchTipsShared(),
);
