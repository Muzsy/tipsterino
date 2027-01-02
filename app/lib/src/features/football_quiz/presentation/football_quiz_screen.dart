import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/domain/bet_slip.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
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
  final _chosen = <String>{};
  String? _requestId;
  bool _sending = false;
  String? _refusal;

  Future<void> _challenge(List<String> friends) async {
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
        _chosen.clear();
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

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final options = ref.watch(footballQuizOptionsProvider);
    final games = ref.watch(footballQuizGamesProvider);
    final friends =
        options.valueOrNull?.friends ?? const <FootballQuizFriend>[];
    final selected = [
      for (final friend in friends)
        if (_chosen.contains(friend.profile.id)) friend.profile.id,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(loc.football_quiz_title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(footballQuizGamesProvider);
              await ref
                  .refresh(footballQuizOptionsProvider.future)
                  .then((_) {}, onError: (_) {});
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const FootballQuizPoster(isFlat: true),
                SectionTitle(loc.football_quiz_invite),
                if (options.isLoading && options.valueOrNull == null)
                  const Center(child: CircularProgressIndicator())
                else if (options.valueOrNull == null)
                  LoadErrorCard(
                    onRetry: () => ref.invalidate(footballQuizOptionsProvider),
                  )
                else if (friends.isEmpty) ...[
                  Text(loc.penalty_no_friends),
                  OutlinedButton(
                    onPressed: () => context.pushNamed('friends'),
                    child: Text(loc.penalty_add_friend),
                  ),
                ] else ...[
                  Text(
                    loc.football_quiz_friends_hint(options.valueOrNull!.hours),
                  ),
                  const SizedBox(height: 8),
                  for (final friend in friends)
                    Card(
                      child: CheckboxListTile(
                        key: ValueKey(friend.profile.id),
                        secondary: PenaltyFace(
                          profile: friend.profile,
                          size: 40,
                        ),
                        title: Text(friend.profile.nickname),
                        subtitle: Text(
                          friend.isHere
                              ? loc.more_less_here
                              : loc.more_less_away,
                        ),
                        value: _chosen.contains(friend.profile.id),
                        onChanged:
                            _sending ||
                                (selected.length >=
                                        FootballQuizGame.maxFriends &&
                                    !_chosen.contains(friend.profile.id))
                            ? null
                            : (checked) => setState(() {
                                _requestId = null;
                                _refusal = null;
                                if (checked == true) {
                                  _chosen.add(friend.profile.id);
                                } else {
                                  _chosen.remove(friend.profile.id);
                                }
                              }),
                      ),
                    ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: selected.isEmpty || _sending
                        ? null
                        : () => _challenge(selected),
                    child: Text(loc.football_quiz_invite),
                  ),
                  if (_sending) const LinearProgressIndicator(),
                  if (_refusal != null)
                    Text(switch (_refusal) {
                      'no_data' => loc.football_quiz_empty,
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
                          game.players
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
          ),
        ),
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
    if (game.isWinner) return football_quiz_won;
    if (game.isTied) return football_quiz_draw;
    return football_quiz_lost;
  }
}
