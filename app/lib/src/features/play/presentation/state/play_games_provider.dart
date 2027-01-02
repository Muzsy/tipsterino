import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/features/football_quiz/presentation/football_quiz_providers.dart';
import 'package:tipsterino/src/features/card_battle/presentation/state/card_battle_providers.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/cups/cups.dart';
import 'package:tipsterino/src/features/machine/presentation/state/machine_providers.dart';
import 'package:tipsterino/src/features/more_less/presentation/state/more_less_providers.dart';
import 'package:tipsterino/src/features/penalty/presentation/state/penalty_providers.dart';
import 'package:tipsterino/src/features/teams/teams.dart';

import '../../domain/play_game.dart';

/// The games of the user from every source.
class PlayGames {
  const PlayGames({
    required this.all,
    required this.failed,
    required this.isLoaded,
  });

  final List<PlayGame> all;

  /// The kinds that could not be loaded.
  final Set<GameKind> failed;

  /// Whether everything has arrived, so that what is missing does not exist.
  final bool isLoaded;

  /// The nearest deadline first.
  List<PlayGame> waitingAt(DateTime now) =>
      all.where((game) => game.isWaitingAt(now)).toList()
        ..sort((a, b) => a.closesAt.compareTo(b.closesAt));

  List<PlayGame> runningAt(DateTime now) =>
      all.where((game) => game.isRunningAt(now)).toList()
        ..sort((a, b) => a.closesAt.compareTo(b.closesAt));

  /// Results of the last days, the latest first.
  List<PlayGame> freshAt(DateTime now) =>
      all.where((game) => game.isFreshAt(now)).toList()
        ..sort((a, b) => b.closedAt!.compareTo(a.closedAt!));
}

final playGamesProvider = Provider.autoDispose<PlayGames>((ref) {
  final open = ref.watch(challengesProvider(false));
  final closed = ref.watch(challengesProvider(true));
  final round = ref.watch(machineRoundProvider);
  final games = ref.watch(machineGamesProvider);
  final match = ref.watch(teamMatchProvider);
  final cups = ref.watch(cupsProvider);
  final penalties = ref.watch(penaltyDuelsProvider);
  final quizzes = ref.watch(moreLessGamesProvider);
  final footballQuizzes = ref.watch(footballQuizGamesProvider);
  final battles = ref.watch(cardBattlesProvider);
  bool hasFailed(AsyncValue<Object?> state) =>
      state.hasError && !state.isLoading;
  return PlayGames(
    all: [
      if (match.valueOrNull case final match?) TeamGame(match),
      if (round.valueOrNull case final round?)
        MachineGame(round, isWeekly: true),
      for (final game in games.valueOrNull ?? const [])
        MachineGame(game, isWeekly: false),
      for (final challenge in [...?open.valueOrNull, ...?closed.valueOrNull])
        ChallengeGame(challenge),
      for (final cup in cups.valueOrNull ?? const [])
        if (cup.hasJoined) CupGame(cup),
      for (final duel in penalties.valueOrNull ?? const []) PenaltyGame(duel),
      for (final game in quizzes.valueOrNull ?? const [])
        MoreLessPlayGame(game),
      for (final game in footballQuizzes.valueOrNull ?? const [])
        FootballQuizPlayGame(game),
      for (final battle in battles.valueOrNull ?? const [])
        CardPlayGame(battle),
    ],
    failed: {
      if (hasFailed(match)) GameKind.team,
      if (hasFailed(round) || hasFailed(games)) GameKind.machine,
      if (hasFailed(open) || hasFailed(closed)) GameKind.challenge,
      if (hasFailed(cups)) GameKind.cup,
      if (hasFailed(penalties)) GameKind.penalty,
      if (hasFailed(quizzes)) GameKind.moreLess,
      if (hasFailed(footballQuizzes)) GameKind.footballQuiz,
      if (hasFailed(battles)) GameKind.cardBattle,
    },
    isLoaded: [
      open,
      closed,
      round,
      games,
      match,
      cups,
      penalties,
      quizzes,
      footballQuizzes,
      battles,
    ].every((state) => state.hasValue && !state.hasError),
  );
});

/// Loads the games of a kind again, all of them without one.
void reloadGames(WidgetRef ref, [GameKind? kind]) {
  if (kind == null || kind == GameKind.team) {
    ref.invalidate(teamMatchProvider);
  }
  if (kind == null || kind == GameKind.machine) {
    ref
      ..invalidate(machineRoundProvider)
      ..invalidate(machineGamesProvider);
  }
  if (kind == null || kind == GameKind.challenge) {
    ref.invalidate(challengesProvider);
  }
  if (kind == null || kind == GameKind.cup) {
    ref.invalidate(cupsProvider);
  }
  if (kind == null || kind == GameKind.penalty) {
    ref.invalidate(penaltyDuelsProvider);
  }
  if (kind == null || kind == GameKind.moreLess) {
    ref.invalidate(moreLessGamesProvider);
  }
  if (kind == null || kind == GameKind.footballQuiz) {
    ref.invalidate(footballQuizGamesProvider);
  }
  if (kind == null || kind == GameKind.cardBattle) {
    ref.invalidate(cardBattlesProvider);
  }
}
