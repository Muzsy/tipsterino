import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/membership/membership.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../machine_labels.dart';
import '../state/machine_providers.dart';

/// The user's games on chosen matches, and the way to a new one.
class MachineGames extends ConsumerWidget {
  const MachineGames({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(machineGamesProvider);
    final canStart = ref.watch(canStartMachineGameProvider);
    final limit = ref
        .watch(appSettingsProvider)
        .valueOrNull?['machine_games_per_day'];
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(loc.machine_games_title),
        Text(
          !canStart
              ? loc.machine_games_used
              : limit == null
              ? loc.machine_games_hint
              : '${loc.machine_games_hint} ${loc.machine_games_limit(limit)}',
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: canStart
              ? () => context.pushNamed('newMachineGame')
              : null,
          icon: const Icon(Icons.add),
          label: Text(loc.highlight_do_machine),
        ),
        if (!canStart) const MembershipButton(),
        const SizedBox(height: 8),
        if (state.hasError && !state.isLoading)
          LoadErrorCard(onRetry: () => ref.invalidate(machineGamesProvider)),
        for (final game in state.valueOrNull ?? const [])
          Card(
            key: ValueKey(game.id),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              title: Text(loc.machineStatus(game, now)),
              subtitle: Text(loc.dateTime(game.matches.first.kickoffAt)),
              trailing: game.isOpenAt(now)
                  ? const Icon(Icons.chevron_right)
                  : Text(
                      loc.machineScore(game),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
              onTap: () => context.pushNamed(
                'machineGame',
                pathParameters: {'gameId': game.id},
              ),
            ),
          ),
      ],
    );
  }
}
