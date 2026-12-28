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

/// Every league with its state, and how many of its matches have odds.
class LeaguesTab extends ConsumerWidget {
  const LeaguesTab({super.key});

  String _label(AppLocalizations loc, LeagueState state) => switch (state) {
    LeagueState.on => loc.admin_league_on,
    LeagueState.reserve => loc.admin_league_reserve,
    LeagueState.off => loc.admin_league_off,
  };

  Future<void> _change(
    BuildContext context,
    WidgetRef ref,
    StaffLeague league,
  ) async {
    final loc = AppLocalizations.of(context)!;
    var state = league.state;
    final isDone = await openStaffForm(
      context,
      StaffFormDialog(
        title: league.name,
        submitLabel: loc.admin_setting_save,
        validate: () => null,
        submit: () async {
          await ref.read(adminRepositoryProvider)!.setLeague(league.id, state);
          return null;
        },
        children: [
          StatefulBuilder(
            builder: (_, setState) => RadioGroup<LeagueState>(
              groupValue: state,
              onChanged: (chosen) => setState(() => state = chosen!),
              child: Column(
                children: [
                  for (final option in LeagueState.values)
                    RadioListTile(
                      contentPadding: EdgeInsets.zero,
                      value: option,
                      title: Text(_label(loc, option)),
                      subtitle: Text(switch (option) {
                        LeagueState.on => loc.admin_league_on_info,
                        LeagueState.reserve => loc.admin_league_reserve_info,
                        LeagueState.off => loc.admin_league_off_info,
                      }),
                    ),
                ],
              ),
            ),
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
                ListTile(
                  title: Text(league.name),
                  subtitle: Text(
                    [
                      ?loc.country(league.countryCode),
                      if (league.state != LeagueState.off)
                        loc.admin_league_odds(league.matches, league.withOdds),
                    ].join(' · '),
                  ),
                  trailing: Text(_label(loc, league.state)),
                  onTap: () => _change(context, ref, league),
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
