import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/matches/presentation/league_labels.dart';
import 'package:tipsterino/src/features/matches/presentation/state/leagues_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';

import '../../domain/staff_league.dart';
import '../state/admin_providers.dart';
import 'staff_form_dialog.dart';

/// Every league with a switch, and how many of its matches have odds.
class LeaguesTab extends ConsumerWidget {
  const LeaguesTab({super.key});

  Future<void> _change(
    BuildContext context,
    WidgetRef ref,
    StaffLeague league,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final isDone = await openStaffForm(
      context,
      StaffFormDialog(
        title: league.name,
        submitLabel: league.isEnabled
            ? loc.admin_setting_turn_off
            : loc.admin_setting_turn_on,
        validate: () => null,
        submit: () async {
          await ref
              .read(adminRepositoryProvider)!
              .setLeague(league.id, isEnabled: !league.isEnabled);
          return null;
        },
        children: [
          Text(
            league.isEnabled
                ? loc.admin_league_off_info
                : loc.admin_league_on_info,
          ),
        ],
      ),
      doneMessage: loc.admin_setting_saved,
    );
    if (!isDone || !context.mounted) return;
    ref
      ..invalidate(staffLeaguesProvider)
      ..invalidate(settingChangesProvider)
      // The match list uses them too.
      ..invalidate(leaguesProvider)
      ..invalidate(upcomingMatchesProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    return ref
        .watch(staffLeaguesProvider)
        .when(
          skipLoadingOnReload: true,
          data: (leagues) => ListView(
            children: [
              for (final league in leagues)
                // Asks first, so the switch itself never moves ahead.
                SwitchListTile(
                  title: Text(league.name),
                  subtitle: Text(
                    [
                      ?loc.country(league.countryCode),
                      if (league.isEnabled)
                        loc.admin_league_odds(league.matches, league.withOdds),
                    ].join(' · '),
                  ),
                  value: league.isEnabled,
                  onChanged: (_) => _change(context, ref, league),
                ),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => MessageView(
            text: loc.unknown_error_try_again,
            actionLabel: loc.common_retry,
            onAction: () => ref.invalidate(staffLeaguesProvider),
          ),
        );
  }
}
