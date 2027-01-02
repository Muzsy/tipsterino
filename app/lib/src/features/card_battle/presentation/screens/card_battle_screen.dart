import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/play/presentation/widgets/quick_game_opponents.dart';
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
      body: QuickGameSetup(
        onRefresh: () => ref
            .refresh(cardBattleOptionsProvider.future)
            .then((_) {}, onError: (_) {}),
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
    );
  }

  List<Widget> _options(AppLocalizations loc, CardBattleOptions options) {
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
      QuickGameOpponents(
        friends: options.friends,
        hint: loc.card_battle_away_hint(hours ?? 24),
        machineHint: hasGames
            ? loc.penalty_machine_ready
            : loc.more_less_machine_used,
        onPlayMachine: hasGames ? () => _start(null) : null,
        isStarting: _isStarting,
        friendAction: (friend) =>
            friend.isHere ? loc.penalty_live : loc.card_battle_send,
        onPlayFriends: (friends) => _start(friends.single.profile),
      ),
    ];
  }
}
