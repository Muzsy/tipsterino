import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/team_invitation.dart';
import '../state/teams_providers.dart';
import '../team_labels.dart';

/// The two buttons that answer an invitation into a team.
class TeamInvitationAnswer extends ConsumerStatefulWidget {
  const TeamInvitationAnswer(this.invitation, {super.key});

  final TeamInvitation invitation;

  @override
  ConsumerState<TeamInvitationAnswer> createState() =>
      _TeamInvitationAnswerState();
}

class _TeamInvitationAnswerState extends ConsumerState<TeamInvitationAnswer> {
  bool _isSending = false;

  Future<void> _answer({required bool accept}) async {
    final loc = AppLocalizations.of(context)!;
    // An answered invitation goes off the screen, and these buttons with it.
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() => _isSending = true);
    String? answer;
    try {
      answer = await ref
          .read(teamsRepositoryProvider)!
          .answerInvitation(widget.invitation.id, accept: accept);
    } catch (error) {
      debugPrint('Answering the team invitation failed: $error');
    }
    if (mounted) setState(() => _isSending = false);
    if (answer != null) container.invalidate(teamInvitationsProvider);
    if (answer == 'joined') {
      container
        ..invalidate(teamProvider)
        ..invalidate(teamMatchProvider);
      router.goNamed('team');
      return;
    }
    if (answer == 'declined') return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            answer == 'invalid'
                ? loc.teams_invitation_gone
                : loc.teamRefusal(answer ?? ''),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton(
          onPressed: _isSending ? null : () => _answer(accept: true),
          child: Text(loc.teams_join),
        ),
        OutlinedButton(
          onPressed: _isSending ? null : () => _answer(accept: false),
          child: Text(loc.teams_not_now),
        ),
      ],
    );
  }
}
