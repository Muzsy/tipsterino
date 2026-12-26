import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/shared/widgets/home_button.dart';

import '../state/challenges_providers.dart';
import '../widgets/challenge_tile.dart';

/// The user's open and closed challenges.
class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: homeButtonWithoutBack(context),
          title: Text(loc.challenges_title),
          bottom: TabBar(
            tabs: [
              Tab(text: loc.challenges_open),
              Tab(text: loc.challenges_closed),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.pushNamed('newChallenge'),
          icon: const Icon(Icons.add),
          label: Text(loc.challenges_new),
        ),
        body: const TabBarView(
          children: [
            _ChallengeList(closed: false),
            _ChallengeList(closed: true),
          ],
        ),
      ),
    );
  }
}

class _ChallengeList extends ConsumerWidget {
  const _ChallengeList({required this.closed});

  final bool closed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(challengesProvider(closed));
    final challenges = state.valueOrNull;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    if (challenges == null || state.hasError) {
      return state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : MessageView(
              text: loc.challenges_load_error,
              actionLabel: loc.common_retry,
              onAction: () => ref.invalidate(challengesProvider(closed)),
            );
    }
    return RefreshIndicator(
      onRefresh: () async {
        try {
          ref.invalidate(challengesProvider(closed));
          await ref.read(challengesProvider(closed).future);
        } catch (_) {
          // The screen shows the failure from the provider's state.
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // Room for the button below the last one.
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
        children: [
          if (challenges.isEmpty)
            MessageView(
              text: closed
                  ? loc.challenges_empty_closed
                  : loc.challenges_empty_open,
            ),
          for (final challenge in challenges)
            ChallengeTile(
              key: ValueKey(challenge.id),
              challenge: challenge,
              now: now,
            ),
        ],
      ),
    );
  }
}
