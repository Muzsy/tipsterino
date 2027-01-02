import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/play/presentation/widgets/quick_game_opponents.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/more_less_game.dart';
import '../start_more_less.dart';
import '../state/more_less_providers.dart';
import '../widgets/more_less_poster.dart';

/// With whom and about which league to play.
class MoreLessScreen extends ConsumerStatefulWidget {
  const MoreLessScreen({super.key});

  @override
  ConsumerState<MoreLessScreen> createState() => _MoreLessScreenState();
}

class _MoreLessScreenState extends ConsumerState<MoreLessScreen> {
  bool _isStarting = false;

  /// Null for any.
  int? _leagueId;

  Future<void> _start(List<FriendProfile> friends) async {
    setState(() => _isStarting = true);
    final game = await startMoreLess(
      context,
      ref,
      friends: friends,
      leagueId: _leagueId,
    );
    if (!mounted) return;
    setState(() => _isStarting = false);
    if (game != null) {
      context.pushNamed('moreLessGame', pathParameters: {'gameId': game.id});
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(moreLessOptionsProvider);
    final options = state.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(loc.more_less_title)),
      body: QuickGameSetup(
        onRefresh: () => ref
            .refresh(moreLessOptionsProvider.future)
            .then((_) {}, onError: (_) {}),
        children: [
          const MoreLessPoster(),
          if (options == null)
            state.hasError && !state.isLoading
                ? LoadErrorCard(
                    onRetry: () => ref.invalidate(moreLessOptionsProvider),
                  )
                : const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  )
          else if (options.leagues.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(loc.more_less_no_data),
              ),
            )
          else
            ..._options(loc, options),
        ],
      ),
    );
  }

  List<Widget> _options(AppLocalizations loc, MoreLessOptions options) {
    final hours = ref.watch(
      appSettingsProvider.select(
        (settings) => settings.valueOrNull?['more_less_answer_hours'],
      ),
    );
    final leagueId = options.leagues.any((league) => league.id == _leagueId)
        ? _leagueId
        : null;
    final canPlayMachine = options.machineLeft > 0;
    return [
      SectionTitle(loc.more_less_league),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final league in [null, ...options.leagues])
            ChoiceChip(
              label: Text(league?.name ?? loc.more_less_any_league),
              selected: league?.id == leagueId,
              onSelected: (_) => setState(() => _leagueId = league?.id),
            ),
        ],
      ),
      QuickGameOpponents(
        friends: options.friends,
        maxFriends: MoreLessOptions.maxFriends,
        hint: loc.more_less_friends_hint(hours ?? 24),
        machineHint: canPlayMachine
            ? loc.more_less_machine_ready
            : loc.more_less_machine_used,
        onPlayMachine: canPlayMachine ? () => _start(const []) : null,
        isStarting: _isStarting,
        onPlayFriends: (friends) =>
            _start([for (final friend in friends) friend.profile]),
      ),
    ];
  }
}
