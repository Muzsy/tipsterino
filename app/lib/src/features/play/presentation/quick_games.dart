import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/card_battle/presentation/state/card_battle_providers.dart';
import 'package:tipsterino/src/features/card_battle/presentation/widgets/card_battle_poster.dart';
import 'package:tipsterino/src/features/football_quiz/presentation/football_quiz_poster.dart';
import 'package:tipsterino/src/features/football_quiz/presentation/football_quiz_providers.dart';
import 'package:tipsterino/src/features/more_less/presentation/state/more_less_providers.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_poster.dart';
import 'package:tipsterino/src/features/penalty/presentation/state/penalty_providers.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_poster.dart';

const quickGamesCatalogSetting = 'quick_games_catalog_enabled';

final quickGamesCatalogEnabledProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?[quickGamesCatalogSetting] == 1,
    ),
  ),
);

/// Stable catalogue order. The overview samples from the same enabled entries.
final quickGamesProvider = Provider.autoDispose<List<QuickGame>>(
  (ref) => [
    if (ref.watch(cardBattleEnabledProvider)) QuickGame.cards,
    if (ref.watch(moreLessEnabledProvider)) QuickGame.moreLess,
    if (ref.watch(penaltyEnabledProvider)) QuickGame.penalty,
    if (ref.watch(footballQuizEnabledProvider)) QuickGame.quiz,
  ],
);

enum QuickGame {
  cards('cardBattle'),
  moreLess('moreLess'),
  penalty('penalty'),
  quiz('footballQuiz');

  const QuickGame(this.routeName);

  final String routeName;

  Widget poster(BuildContext context, {bool? isFlat, bool compact = false}) {
    void open() => context.pushNamed(routeName);
    final flat = compact ? false : isFlat;

    return switch (this) {
      cards => CardBattlePoster(isFlat: flat, compact: compact, onTap: open),
      moreLess => MoreLessPoster(isFlat: flat, compact: compact, onTap: open),
      penalty => PenaltyPoster(isFlat: flat, compact: compact, onTap: open),
      quiz => FootballQuizPoster(
        isFlat: flat ?? true,
        compact: compact,
        onTap: open,
      ),
    };
  }
}
