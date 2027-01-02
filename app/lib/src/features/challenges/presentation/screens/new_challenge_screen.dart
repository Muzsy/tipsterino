import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';
import 'package:tipsterino/src/features/membership/membership.dart';

import '../../domain/challenge.dart';
import '../challenge_labels.dart';
import '../state/challenges_providers.dart';
import '../widgets/challenge_rules.dart';
import '../widgets/tip_chooser.dart';

/// Second step of a new challenge: the matches with the user's own tips.
class NewChallengeScreen extends ConsumerStatefulWidget {
  const NewChallengeScreen({
    super.key,
    required this.friendId,
    this.fromSlip = false,
    this.fromTicketId,
  });

  final String friendId;

  /// Whether it starts with the tips of the bet slip. The slip itself stays.
  final bool fromSlip;

  /// Optional submitted ticket id whose still-open tips are prefilled.
  final String? fromTicketId;

  @override
  ConsumerState<NewChallengeScreen> createState() => _NewChallengeScreenState();
}

class _NewChallengeScreenState extends ConsumerState<NewChallengeScreen> {
  /// The same for every try, so a lost answer cannot create two challenges.
  final _requestId = newRequestId();

  void _show(String message) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _send(ChallengeTips tips) async {
    final loc = AppLocalizations.of(context)!;
    ChallengeAnswer? answer;
    try {
      answer = await ref
          .read(challengesRepositoryProvider)
          ?.create(
            requestId: _requestId,
            friendId: widget.friendId,
            tips: tips,
          );
    } catch (error) {
      debugPrint('Creating the challenge failed: $error');
    }
    if (!mounted) return;
    switch (answer) {
      case ChallengeSaved(:final challenge):
        ref
          ..invalidate(challengesProvider)
          ..invalidate(challengesLeftProvider);
        // Back leads to the list, not to a second challenge.
        context.goNamed(
          'challenge',
          pathParameters: {'challengeId': challenge.id},
        );
      case final ChallengeRefused refusal:
        if (refusal.reason == 'matches_unavailable') {
          ref.invalidate(upcomingMatchesProvider);
        }
        if (refusal.reason == 'too_many_challenges') {
          ref.invalidate(challengesLeftProvider);
        }
        if (refusal.reason == 'declined_today') {
          ref.invalidate(declinedTodayProvider);
        }
        _show(loc.challengeRefusal(refusal));
      case null:
        _show(loc.challenges_error_generic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final name =
        ref
            .watch(publicProfileProvider(widget.friendId))
            .valueOrNull
            ?.nickname ??
        loc.challenges_friend;
    final declined = ref.watch(declinedTodayProvider).valueOrNull ?? const {};
    final isUsedUp = ref.watch(challengesLeftProvider).valueOrNull == 0;
    final obstacle = isUsedUp
        ? loc.challenges_used
        : declined.contains(widget.friendId)
        ? loc.challenges_error_declined_today
        : null;
    if (obstacle != null) {
      return Scaffold(
        appBar: AppBar(title: Text(loc.challenges_new)),
        body: isUsedUp && ref.watch(canJoinProvider)
            ? MessageView(
                text: obstacle,
                actionLabel: loc.membership_open,
                onAction: () => context.pushNamed('membership'),
              )
            : MessageView(text: obstacle),
      );
    }
    return TipChooser(
      title: loc.challenges_new,
      intro: (min, max) => min == null || max == null
          ? loc.challenges_choose_any(name)
          : loc.challenges_choose(min, max, name),
      rules: const ChallengeRules(),
      sendLabel: loc.challenges_send,
      onSend: _send,
      fromSlip: widget.fromSlip,
      fromTicketId: widget.fromTicketId,
    );
  }
}
