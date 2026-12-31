import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';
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
  final _chosen = <String>{};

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
      body: RefreshIndicator(
        onRefresh: () => ref
            .refresh(moreLessOptionsProvider.future)
            .then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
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
      ),
    );
  }

  List<Widget> _options(AppLocalizations loc, MoreLessOptions options) {
    final textTheme = Theme.of(context).textTheme;
    final hours = ref.watch(
      appSettingsProvider.select(
        (settings) => settings.valueOrNull?['more_less_answer_hours'],
      ),
    );
    // Somebody may have gone since they were chosen.
    final friends = [
      for (final friend in options.friends)
        if (_chosen.contains(friend.profile.id)) friend.profile,
    ];
    final leagueId = options.leagues.any((league) => league.id == _leagueId)
        ? _leagueId
        : null;
    final canPlayMachine = !_isStarting && options.machineLeft > 0;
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
      SectionTitle(loc.penalty_opponents),
      Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: canPlayMachine ? () => _start(const []) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              spacing: 12,
              children: [
                const PenaltyFace(profile: null, size: 52),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(loc.penalty_machine, style: textTheme.titleMedium),
                      Text(
                        options.machineLeft > 0
                            ? loc.more_less_machine_ready
                            : loc.more_less_machine_used,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: canPlayMachine ? () => _start(const []) : null,
                  child: Text(loc.penalty_play),
                ),
              ],
            ),
          ),
        ),
      ),
      SectionTitle(loc.more_less_friends),
      if (options.friends.isEmpty) ...[
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(loc.penalty_no_friends, style: textTheme.bodySmall),
        ),
        OutlinedButton(
          onPressed: () => context.pushNamed('friends'),
          child: Text(loc.penalty_add_friend),
        ),
      ] else ...[
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            loc.more_less_friends_hint(hours ?? 24),
            style: textTheme.bodySmall,
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) => CardGrid(
            columns: constraints.maxWidth ~/ 116 < 3
                ? 3
                : constraints.maxWidth ~/ 116,
            children: [
              for (final friend in options.friends)
                _Friend(
                  key: ValueKey(friend.profile.id),
                  friend: friend,
                  isChosen: _chosen.contains(friend.profile.id),
                  onTap:
                      friends.length >= MoreLessOptions.maxFriends &&
                          !_chosen.contains(friend.profile.id)
                      ? null
                      : () => setState(() {
                          if (!_chosen.remove(friend.profile.id)) {
                            _chosen.add(friend.profile.id);
                          }
                        }),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _isStarting || friends.isEmpty
              ? null
              : () => _start(friends),
          child: Text(
            friends.isEmpty
                ? loc.more_less_choose_friend
                : loc.more_less_play_friends(friends.length),
          ),
        ),
      ],
    ];
  }
}

class _Friend extends StatelessWidget {
  const _Friend({
    super.key,
    required this.friend,
    required this.isChosen,
    required this.onTap,
  });

  final MoreLessFriend friend;
  final bool isChosen;

  /// Null when there are enough already.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final palette = AppSkin.of(context).palette;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      selected: isChosen,
      button: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        color: isChosen ? palette.tint : null,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 12,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      PenaltyFace(profile: friend.profile, size: 54),
                      Text(
                        friend.profile.nickname,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall,
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 5,
                        children: [
                          Icon(
                            friend.isHere
                                ? Icons.circle
                                : Icons.circle_outlined,
                            size: 10,
                            color: friend.isHere
                                ? palette.success
                                : palette.muted,
                          ),
                          Flexible(
                            child: Text(
                              friend.isHere
                                  ? loc.more_less_here
                                  : loc.more_less_away,
                              style: textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (isChosen)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Icon(Icons.check_circle, color: palette.success),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
