import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import 'app_settings.dart';

/// Tells the server that the signed-in user is here today. Nothing else is sent,
/// and nothing at all while the statistics are off.
final visitProvider = FutureProvider.autoDispose<void>((ref) async {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return;
  final isOn = await ref.watch(
    appSettingsProvider.selectAsync(
      (settings) => settings?['visit_stats_enabled'] == 1,
    ),
  );
  if (!isOn) return;
  try {
    await client.rpc<void>('record_visit');
  } catch (error) {
    debugPrint('Recording the visit failed: $error');
  }
});
