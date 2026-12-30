import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../state/first_players_providers.dart';
import 'first_player_sheet.dart';
import 'ice_block.dart';

/// The block of ice that waits for the user on the home page, nothing without one.
class FirstPlayerSurprise extends ConsumerWidget {
  const FirstPlayerSurprise({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null ||
        ref.watch(myFirstPlayerProvider).valueOrNull != true) {
      return const SizedBox.shrink();
    }
    final loc = AppLocalizations.of(context)!;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const ExcludeSemantics(child: IceBlock(cracks: 0, width: 52)),
        title: Text(loc.og_someone),
        subtitle: Text(loc.og_card_hint),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => showFirstPlayer(context, userId: userId, isNew: true),
      ),
    );
  }
}
