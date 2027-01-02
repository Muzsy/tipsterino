import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/domain/bet_slip.dart';
import 'package:tipsterino/src/features/play/presentation/widgets/quick_game_opponents.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../domain/football_quiz.dart';
import 'football_quiz_poster.dart';
import 'football_quiz_providers.dart';

class FootballQuizScreen extends ConsumerStatefulWidget {
  const FootballQuizScreen({super.key});

  @override
  ConsumerState<FootballQuizScreen> createState() => _FootballQuizScreenState();
}

class _FootballQuizScreenState extends ConsumerState<FootballQuizScreen> {
  int _completedStarts = 0;
  String? _requestFriends;
  String? _requestId;
  String? _machineRequestId;
  bool _sending = false;
  String? _refusal;

  Future<void> _challenge(List<String> friends) async {
    final requestFriends = (friends.toList()..sort()).join(',');
    if (_requestFriends != requestFriends) {
      _requestFriends = requestFriends;
      _requestId = null;
    }
    setState(() {
      _sending = true;
      _refusal = null;
    });
    try {
      final result = await ref
          .read(footballQuizRepositoryProvider)
          ?.challenge(_requestId ??= newRequestId(), friends);
      if (!mounted) return;
      if (result?.id case final id?) {
        _completedStarts++;
        _requestId = null;
        ref.invalidate(footballQuizGamesProvider);
        context.pushNamed('footballQuizGame', pathParameters: {'gameId': id});
      } else {
        _refusal = result?.reason ?? 'error';
        if (result?.reason != null) _requestId = null;
      }
    } catch (_) {
      if (mounted) _refusal = 'error';
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _startMachine() async {
    setState(() {
      _sending = true;
      _refusal = null;
    });
    try {
      final result = await ref
          .read(footballQuizRepositoryProvider)
          ?.startMachine(_machineRequestId ??= newRequestId());
      if (!mounted) return;
      if (result?.id case final id?) {
        _machineRequestId = null;
        ref.invalidate(footballQuizGamesProvider);
        ref.invalidate(footballQuizOptionsProvider);
        context.pushNamed('footballQuizGame', pathParameters: {'gameId': id});
      } else {
        _refusal = result?.reason ?? 'error';
        if (result?.reason == 'too_many_games') {
          ref.invalidate(footballQuizOptionsProvider);
        }
        if (result?.reason != null) _machineRequestId = null;
      }
    } catch (_) {
      if (mounted) _refusal = 'error';
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final options = ref.watch(footballQuizOptionsProvider);
    final games = ref.watch(footballQuizGamesProvider);
    final setup = options.valueOrNull;
    final machineLeft = setup?.machineLeft;
    return Scaffold(
      appBar: AppBar(title: Text(loc.football_quiz_title)),
      body: QuickGameSetup(
        onRefresh: () async {
          ref.invalidate(footballQuizGamesProvider);
          await ref
              .refresh(footballQuizOptionsProvider.future)
              .then((_) {}, onError: (_) {});
        },
        children: [
          const FootballQuizPoster(isFlat: true),
          if (options.isLoading && setup == null)
            const Center(child: CircularProgressIndicator())
          else if (setup == null)
            LoadErrorCard(
              onRetry: () => ref.invalidate(footballQuizOptionsProvider),
            )
          else ...[
            QuickGameOpponents(
              key: ValueKey(_completedStarts),
              friends: [
                for (final friend in setup.friends)
                  (profile: friend.profile, isHere: friend.isHere),
              ],
              maxFriends: FootballQuizGame.maxFriends,
              hint: loc.football_quiz_friends_hint(setup.hours),
              machineHint: machineLeft == null
                  ? null
                  : machineLeft > 0
                  ? loc.more_less_machine_ready
                  : loc.more_less_machine_used,
              onPlayMachine: machineLeft != null && machineLeft > 0
                  ? _startMachine
                  : null,
              isStarting: _sending,
              onSelectionChanged: () => setState(() {
                _requestId = null;
                _refusal = null;
              }),
              onPlayFriends: (friends) =>
                  _challenge([for (final friend in friends) friend.profile.id]),
            ),
            if (_sending) const LinearProgressIndicator(),
            if (_refusal != null)
              Text(switch (_refusal) {
                'no_data' => loc.football_quiz_empty,
                'too_many_games' => loc.more_less_machine_used,
                'already_open' => loc.football_quiz_already_open,
                'declined_today' ||
                'not_friends' => loc.football_quiz_invite_unavailable,
                _ => loc.unknown_error_try_again,
              }),
          ],
          if (games.hasError)
            LoadErrorCard(
              onRetry: () => ref.invalidate(footballQuizGamesProvider),
            ),
          if (games.valueOrNull case final history?
              when history.isNotEmpty) ...[
            SectionTitle(loc.football_quiz_games),
            for (final game in history)
              Card(
                child: ListTile(
                  title: Text(
                    game.isMachine
                        ? loc.penalty_machine
                        : game.players
                              .where((player) => player != game.me)
                              .map((player) => player.profile.nickname)
                              .where((name) => name.isNotEmpty)
                              .join(', '),
                  ),
                  subtitle: Text(loc.footballQuizStatus(game)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.pushNamed(
                    'footballQuizGame',
                    pathParameters: {'gameId': game.id},
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

extension FootballQuizStatusLabel on AppLocalizations {
  String footballQuizStatus(FootballQuizGame game) {
    if (game.isOpen) {
      return switch (game.me.status) {
        'invited' => football_quiz_invited,
        'playing' => football_quiz_playing,
        'declined' => football_quiz_declined,
        _ => football_quiz_waiting,
      };
    }
    if (!game.isFinished || game.me.score == null) return football_quiz_expired;
    if (game.isMachine) {
      if (game.isWinner) return machine_status_won;
      if (game.isTied) return machine_status_draw;
      return machine_status_lost;
    }
    if (game.isWinner) return football_quiz_won;
    if (game.isTied) return football_quiz_draw;
    return football_quiz_lost;
  }
}
