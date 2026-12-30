import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/tip_hints_repository.dart';
import '../../domain/tip_hint.dart';

/// Whether the server has the tip helper.
final tipHelperEnabledProvider = Provider<bool>(
  (ref) => ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?['tip_helper_enabled'] == 1,
    ),
  ),
);

/// Whether the user wants the tip helper on this device. On until switched off.
final tipHelperWantedProvider = AsyncNotifierProvider<TipHelperWanted, bool>(
  TipHelperWanted.new,
);

class TipHelperWanted extends AsyncNotifier<bool> {
  static const _key = 'tip_helper';

  @override
  Future<bool> build() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_key) ?? true;
    } catch (error) {
      debugPrint('Loading the switch of the tip helper failed: $error');
      return true;
    }
  }

  Future<void> set({required bool isWanted}) async {
    state = AsyncData(isWanted);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, isWanted);
    } catch (error) {
      debugPrint('Saving the switch of the tip helper failed: $error');
    }
  }
}

/// The matches where the user folded the helper, until the app is closed.
final foldedTipHelpersProvider = StateProvider<Set<int>>((_) => const {});

/// Null when Supabase is not configured or nobody is signed in: a guest has no
/// settings to switch the helper off.
final tipHintsRepositoryProvider = Provider<TipHintsRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseTipHintsRepository(client);
});

/// Empty while the helper is off, here or on the server.
final tipHintsProvider = FutureProvider.autoDispose<Map<int, TipHint>>((
  ref,
) async {
  ref.keepBetweenPages();
  final isOn =
      ref.watch(tipHelperEnabledProvider) &&
      (ref.watch(tipHelperWantedProvider).valueOrNull ?? false);
  final repository = ref.watch(tipHintsRepositoryProvider);
  if (!isOn || repository == null) return const {};
  return repository.fetch();
});
