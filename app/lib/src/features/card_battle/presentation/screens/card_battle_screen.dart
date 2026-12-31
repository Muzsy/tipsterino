import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/card_battle.dart';
import '../start_card_battle.dart';
import '../state/card_battle_providers.dart';
import '../widgets/card_battle_poster.dart';

/// With whom and with the clubs of which league to play.
class CardBattleScreen extends ConsumerStatefulWidget {
  const CardBattleScreen({super.key});

  @override
  ConsumerState<CardBattleScreen> createState() => _CardBattleScreenState();
}

class _CardBattleScreenState extends ConsumerState<CardBattleScreen> {
  bool _isStarting = false;

  /// Null for any.
  int? _leagueId;

  Future<void> _start(FriendProfile? friend) async {
    setState(() => _isStarting = true);
    final battle = await startCardBattle(
      context,
      ref,
      friend: friend,
      leagueId: _leagueId,
    );
    if (!mounted) return;
    setState(() => _isStarting = false);
    if (battle != null) {
      context.pushNamed(
        'cardBattleGame',
        pathParameters: {'battleId': battle.id},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(cardBattleOptionsProvider);
    final options = state.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(loc.card_battle_title)),
      body: RefreshIndicator(
        onRefresh: () => ref
            .refresh(cardBattleOptionsProvider.future)
            .then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const CardBattlePoster(),
            if (options == null)
              state.hasError && !state.isLoading
                  ? LoadErrorCard(
                      onRetry: () => ref.invalidate(cardBattleOptionsProvider),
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
                  child: Text(loc.card_battle_no_data),
                ),
              )
            else
              ..._options(loc, options),
          ],
        ),
      ),
    );
  }

  List<Widget> _options(AppLocalizations loc, CardBattleOptions options) {
    final textTheme = Theme.of(context).textTheme;
    final hours = ref.watch(
      appSettingsProvider.select(
        (settings) => settings.valueOrNull?['card_battle_answer_hours'],
      ),
    );
    final leagueId = options.leagues.any((league) => league.id == _leagueId)
        ? _leagueId
        : null;
    final hasGames = options.machineLeft > 0;
    return [
      SectionTitle(loc.card_battle_league_title),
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
      _Opponent(
        profile: null,
        name: loc.penalty_machine,
        hint: hasGames ? loc.penalty_machine_ready : loc.more_less_machine_used,
        action: loc.penalty_play,
        onTap: _isStarting || !hasGames ? null : () => _start(null),
      ),
      for (final friend in options.friends)
        _Opponent(
          key: ValueKey(friend.profile.id),
          profile: friend.profile,
          name: friend.profile.nickname,
          hint: friend.isHere ? loc.penalty_is_here : loc.penalty_is_away,
          isHere: friend.isHere,
          action: friend.isHere ? loc.penalty_live : loc.card_battle_send,
          onTap: _isStarting ? null : () => _start(friend.profile),
        ),
      const SizedBox(height: 8),
      if (options.friends.isEmpty) ...[
        Text(loc.penalty_no_friends, style: textTheme.bodySmall),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => context.pushNamed('friends'),
          child: Text(loc.penalty_add_friend),
        ),
      ] else
        Text(
          loc.card_battle_away_hint(hours ?? 24),
          style: textTheme.bodySmall,
        ),
    ];
  }
}

class _Opponent extends StatelessWidget {
  const _Opponent({
    super.key,
    required this.profile,
    required this.name,
    required this.hint,
    required this.action,
    required this.onTap,
    this.isHere,
  });

  /// Null for the machine.
  final FriendProfile? profile;
  final String name;
  final String hint;
  final String action;
  final VoidCallback? onTap;

  /// Null for the machine.
  final bool? isHere;

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    final textTheme = Theme.of(context).textTheme;
    final isHere = this.isHere;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            spacing: 12,
            children: [
              PenaltyFace(profile: profile, size: 52),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium,
                    ),
                    Row(
                      spacing: 5,
                      children: [
                        if (isHere != null)
                          Icon(
                            isHere ? Icons.circle : Icons.circle_outlined,
                            size: 10,
                            color: isHere ? palette.success : palette.muted,
                          ),
                        Flexible(child: Text(hint, style: textTheme.bodySmall)),
                      ],
                    ),
                  ],
                ),
              ),
              FilledButton(onPressed: onTap, child: Text(action)),
            ],
          ),
        ),
      ),
    );
  }
}
