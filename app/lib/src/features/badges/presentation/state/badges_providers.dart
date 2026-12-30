import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/badges_repository.dart';
import '../../domain/badge.dart';

/// Null when Supabase is not configured or nobody is signed in.
final badgesRepositoryProvider = Provider<BadgesRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseBadgesRepository(client);
});

/// The badges of a user, the own ones for null. The value is null while the
/// server has the feature switched off, and when the owner hides them.
final badgesProvider = FutureProvider.autoDispose
    .family<List<UserBadge>?, String?>((ref, userId) async {
      if (userId == null) ref.keepBetweenPages();
      final repository = ref.watch(badgesRepositoryProvider);
      final isOn = ref.watch(
        appSettingsProvider.select(
          (settings) => settings.valueOrNull?['badges_enabled'] == 1,
        ),
      );
      return isOn ? repository?.fetch(userId) : null;
    });
