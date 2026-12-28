import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/level_looks_repository.dart';
import '../../domain/level_look.dart';

/// Null when Supabase is not configured or nobody is signed in.
final levelLooksRepositoryProvider = Provider<LevelLooksRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseLevelLooksRepository(client);
});

/// Null also while the server has the feature switched off.
final _activeRepositoryProvider = Provider<LevelLooksRepository?>((ref) {
  final repository = ref.watch(levelLooksRepositoryProvider);
  if (repository == null) return null;
  final isOn = ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?['level_rewards_enabled'] == 1,
    ),
  );
  return isOn ? repository : null;
});

/// Asks for the avatars of a screen in one call. Invalidate it to load every look
/// again.
final lookLoaderProvider = Provider<LookLoader?>((ref) {
  final repository = ref.watch(_activeRepositoryProvider);
  return repository == null ? null : LookLoader(repository);
});

class LookLoader {
  LookLoader(this._repository);

  final LevelLooksRepository _repository;
  final _waiting = <String, Completer<LevelLook?>>{};

  Future<LevelLook?> load(String userId) {
    if (_waiting.isEmpty) scheduleMicrotask(_send);
    return (_waiting[userId] ??= Completer()).future;
  }

  Future<void> _send() async {
    final waiting = Map.of(_waiting);
    _waiting.clear();
    final ids = [...waiting.keys];
    const size = LevelLooksRepository.maxUsers;
    for (var start = 0; start < ids.length; start += size) {
      final part = ids.skip(start).take(size).toList();
      try {
        final looks = await _repository.fetchLooks(part);
        for (final id in part) {
          waiting[id]!.complete(looks[id]);
        }
      } catch (error, stack) {
        for (final id in part) {
          waiting[id]!.completeError(error, stack);
        }
      }
    }
  }
}

/// What a user wears. Null when nothing, or when it cannot be seen. Kept, because
/// the same avatars come again on every screen.
final lookProvider = FutureProvider.family<LevelLook?, String>(
  (ref, userId) async => ref.watch(lookLoaderProvider)?.load(userId),
);

/// Null while the feature is off.
final levelRewardsProvider = FutureProvider.autoDispose<LevelRewards?>(
  (ref) async => ref.watch(_activeRepositoryProvider)?.fetchRewards(),
);
