import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../machine_labels.dart';
import '../state/machine_providers.dart';

/// The weekly round for the home screen. Without one, and for somebody who missed
/// it, the way to a game on chosen matches, or nothing while that is off.
class MachineBlock extends ConsumerWidget {
  const MachineBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(machineRoundProvider);
    final round = state.valueOrNull;
    final hasError = state.hasError && !state.isLoading;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final isShown = round != null && round.isActiveAt(now);
    final hasResult = round?.result != null;
    final hasGames = ref.watch(canStartMachineGameProvider);
    if (!isShown && !hasError && !hasGames) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(loc.machine_title),
        if (hasError)
          LoadErrorCard(onRetry: () => ref.invalidate(machineRoundProvider))
        else if (!isShown)
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.smart_toy_outlined),
              title: Text(loc.highlight_do_machine),
              subtitle: Text(loc.play_machine_any_time),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.pushNamed('machine'),
            ),
          )
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.smart_toy_outlined),
              title: Text(
                hasResult ? loc.machineStatus(round, now) : loc.machine_versus,
              ),
              subtitle: hasResult
                  ? null
                  : Text(
                      loc.machineStatus(round, now),
                      style: round.hasTipped
                          ? null
                          : textTheme.titleSmall?.copyWith(
                              color: AppSkin.of(context).palette.link,
                            ),
                    ),
              trailing: round.isOpenAt(now)
                  ? const Icon(Icons.chevron_right)
                  : Text(loc.machineScore(round), style: textTheme.titleMedium),
              onTap: () => context.pushNamed('machine'),
            ),
          ),
      ],
    );
  }
}
