import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/membership/membership.dart';

import '../../domain/cup.dart';
import '../cup_labels.dart';
import '../state/cups_providers.dart';
import '../widgets/cup_answer.dart';
import '../widgets/cup_stage.dart';
import '../widgets/start_cup_label.dart';
import '../widgets/trophy_picture.dart';

/// The user's cups and invitations, and the way to a new one.
class CupsScreen extends ConsumerWidget {
  const CupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(cupsProvider);
    final cups = state.valueOrNull;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text(loc.cups_title)),
      body: cups != null
          ? RefreshIndicator(
              onRefresh: () => ref
                  .refresh(cupsProvider.future)
                  .then((_) {}, onError: (_) {}),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (cups.isEmpty)
                    CupStage(
                      trophy: CupTrophy.classic,
                      children: [
                        Text(
                          loc.cups_intro_title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(loc.cups_intro, textAlign: TextAlign.center),
                      ],
                    ),
                  for (final cup in cups) CupTile(cup: cup, now: now),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => context.pushNamed(
                      ref.watch(canJoinProvider) ? 'membership' : 'newCup',
                    ),
                    icon: const Icon(Icons.add),
                    label: StartCupLabel(loc.cups_new),
                  ),
                ],
              ),
            )
          : state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : MessageView.error(
              text: loc.cups_load_error,
              onRetry: () => ref.invalidate(cupsProvider),
            ),
    );
  }
}

/// A cup in a list. An invitation can be answered right there.
class CupTile extends StatelessWidget {
  const CupTile({super.key, required this.cup, required this.now});

  final Cup cup;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final tile = ListTile(
      leading: TrophyPicture(cup.trophy, height: 48),
      title: Text(cup.name),
      subtitle: Text(
        cup.hasJoined
            ? loc.cupStatus(cup, now)
            : loc.cups_invitation(
                cup.organiser?.nickname ?? loc.teams_hidden_member,
              ),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.pushNamed('cup', pathParameters: {'cupId': cup.id}),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: cup.hasJoined
          ? tile
          : Column(
              children: [
                tile,
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: CupAnswer(cup),
                ),
              ],
            ),
    );
  }
}
