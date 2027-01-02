import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';

import '../data/football_quiz_repository.dart';
import '../domain/football_quiz.dart';

const footballQuizSetting = 'football_quiz_enabled';
const footballQuizChallengesSetting = 'football_quiz_challenges_enabled';

final footballQuizEnabledProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(
    appSettingsProvider.select(
      (settings) =>
          settings.valueOrNull?[footballQuizSetting] == 1 &&
          settings.valueOrNull?[footballQuizChallengesSetting] == 1,
    ),
  ),
);

final footballQuizRepositoryProvider = Provider<FootballQuizRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  return client == null ? null : SupabaseFootballQuizRepository(client);
});

final footballQuizOptionsProvider = FutureProvider.autoDispose((ref) async {
  final repository = ref.watch(footballQuizRepositoryProvider);
  return repository?.options();
});

final footballQuizGamesProvider =
    FutureProvider.autoDispose<List<FootballQuizGame>>((ref) async {
      if (!ref.watch(footballQuizEnabledProvider)) return const [];
      final repository = ref.watch(footballQuizRepositoryProvider);
      return await repository?.games() ?? const [];
    });
