import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';

import '../state/challenges_providers.dart';
import '../widgets/challenge_tile.dart';

/// The user's open and closed challenges.
class ChallengesScreen extends ConsumerStatefulWidget {
  const ChallengesScreen({super.key});

  @override
  ConsumerState<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends ConsumerState<ChallengesScreen>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 2, vsync: this);

  /// Whether the first tab is settled: from then on only the user switches.
  bool _tabChosen = false;

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() => _tabChosen = true);
    ref.listenManual(startsOnClosedProvider, (_, startsOnClosed) {
      if (_tabChosen || startsOnClosed == null) return;
      _tabChosen = true;
      if (startsOnClosed) _tabs.index = 1;
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.challenges_title),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            _ChallengesTab(label: loc.challenges_open, closed: false),
            _ChallengesTab(label: loc.challenges_closed, closed: true),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.pushNamed('newChallenge'),
        icon: const Icon(Icons.add),
        label: Text(loc.challenges_new),
      ),
      body: TabBarView(
        controller: _tabs,
        children: const [
          _ChallengeList(closed: false),
          _ChallengeList(closed: true),
        ],
      ),
    );
  }
}

/// A tab with the number of its challenges that have something new.
class _ChallengesTab extends ConsumerWidget {
  const _ChallengesTab({required this.label, required this.closed});

  final String label;
  final bool closed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(challengeNewsProvider(closed));
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          if (count > 0) ...[
            const SizedBox(width: 8),
            Badge.count(count: count, maxCount: 99),
          ],
        ],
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
          : MessageView.error(
              text: loc.challenges_load_error,
              onRetry: () => ref.invalidate(challengesProvider(closed)),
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
              scene: closed ? MessageScene.games : MessageScene.challenge,
              text: closed
                  ? loc.challenges_empty_closed
                  : loc.challenges_empty_open,
              hint: closed ? null : loc.challenges_empty_hint,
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
