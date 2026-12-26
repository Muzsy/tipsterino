import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';

import '../state/teams_providers.dart';

/// Shows [child] unless teams are switched off, so an address that was typed in
/// opens nothing of them either.
class TeamsGate extends ConsumerWidget {
  const TeamsGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Without the settings [child] tells what went wrong.
    if (!ref.watch(appSettingsProvider).hasValue ||
        ref.watch(teamsEnabledProvider)) {
      return child;
    }
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(loc.teams_title)),
      body: MessageView(text: loc.teams_unavailable),
    );
  }
}
