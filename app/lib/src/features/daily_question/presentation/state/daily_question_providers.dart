import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/daily_question_repository.dart';
import '../../domain/daily_question.dart';

/// Null when Supabase is not configured or nobody is signed in.
final dailyQuestionRepositoryProvider = Provider<DailyQuestionRepository?>((
  ref,
) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseDailyQuestionRepository(client);
});

class DailyQuestionNotifier
    extends AutoDisposeAsyncNotifier<DailyQuestionBoard?> {
  /// Null while the server has the feature switched off.
  @override
  Future<DailyQuestionBoard?> build() async {
    ref.keepBetweenPages();
    final repository = ref.watch(dailyQuestionRepositoryProvider);
    final isOn = ref.watch(
      appSettingsProvider.select(
        (settings) => settings.valueOrNull?['daily_question_enabled'] == 1,
      ),
    );
    return isOn ? repository?.fetch() : null;
  }

  /// A failure is thrown and leaves the shown question alone.
  Future<void> answer(int questionId, QuestionAnswer answer) async {
    // A load that is still running would bring back the open question.
    await future.then((_) {}, onError: (_) {});
    final board = await ref
        .read(dailyQuestionRepositoryProvider)!
        .answer(questionId, answer);
    state = AsyncData(board);
  }
}

final dailyQuestionProvider =
    AutoDisposeAsyncNotifierProvider<
      DailyQuestionNotifier,
      DailyQuestionBoard?
    >(DailyQuestionNotifier.new);
