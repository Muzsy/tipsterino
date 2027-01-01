import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';

import '../data/football_quiz_repository.dart';

const footballQuizSetting = 'football_quiz_enabled';

final footballQuizEnabledProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?[footballQuizSetting] == 1,
    ),
  ),
);

final footballQuizRepositoryProvider = Provider<FootballQuizRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  return client == null ? null : SupabaseFootballQuizRepository(client);
});
