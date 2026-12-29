import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/wallet/wallet.dart';

import '../../data/home_highlights_repository.dart';
import '../../domain/home_highlight.dart';

/// Null when Supabase is not configured or nobody is signed in.
final homeHighlightsRepositoryProvider = Provider<HomeHighlightsRepository?>((
  ref,
) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseHomeHighlightsRepository(client);
});

/// Whether the profile card is on the home screen.
final homeCardEnabledProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?['home_highlights_enabled'] == 1,
    ),
  ),
);

final homeHighlightsProvider = FutureProvider.autoDispose<List<HomeHighlight>>((
  ref,
) async {
  // A new balance means a new ticket, a payout or a bonus.
  ref.watch(walletBalanceProvider.select((balance) => balance.valueOrNull));
  return await ref.watch(homeHighlightsRepositoryProvider)?.fetch() ?? const [];
});
