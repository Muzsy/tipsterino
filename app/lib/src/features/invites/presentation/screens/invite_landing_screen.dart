import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/auth/presentation/widgets/auth_page.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/cups/cups.dart';
import 'package:tipsterino/src/features/cups/presentation/cup_labels.dart';
import 'package:tipsterino/src/features/cups/presentation/widgets/trophy_picture.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/teams/presentation/team_labels.dart';
import 'package:tipsterino/src/features/teams/teams.dart';
import 'package:tipsterino/src/shared/widgets/home_button.dart';
import 'package:tipsterino/src/shared/widgets/legal_links.dart';

import '../../domain/invite.dart';
import '../state/invites_providers.dart';

/// What an invite link opens. A guest can sign up with it, a member gets the
/// friend request or joins the team right away.
class InviteLandingScreen extends ConsumerStatefulWidget {
  const InviteLandingScreen({super.key, required this.code});

  final String code;

  @override
  ConsumerState<InviteLandingScreen> createState() =>
      _InviteLandingScreenState();
}

class _InviteLandingScreenState extends ConsumerState<InviteLandingScreen> {
  bool _isSending = false;
  RedeemResult? _result;

  /// Why the user could not join the team or the cup, as the server says it.
  String? _teamAnswer;
  String? _cupAnswer;

  Future<void> _redeem() async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isSending = true);
    RedeemResult? result;
    try {
      result = await ref.read(invitesRepositoryProvider)!.redeem(widget.code);
    } catch (error) {
      debugPrint('Opening the invite failed: $error');
    }
    if (!mounted) return;
    setState(() {
      _isSending = false;
      _result = result;
    });
    if (result == null) _showError(loc);
  }

  Future<void> _join() async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isSending = true);
    String? answer;
    try {
      answer = await ref.read(teamsRepositoryProvider)!.join(widget.code);
    } catch (error) {
      debugPrint('Joining the team failed: $error');
    }
    if (!mounted) return;
    if (answer == 'joined' || answer == 'member') {
      ref
        ..invalidate(teamProvider)
        ..invalidate(teamMatchProvider);
      context.goNamed('team');
      return;
    }
    setState(() {
      _isSending = false;
      _teamAnswer = answer;
    });
    if (answer == null) _showError(loc);
  }

  Future<void> _joinCup() async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isSending = true);
    ({String status, String? cupId})? answer;
    try {
      answer = await ref.read(cupsRepositoryProvider)!.join(widget.code);
    } catch (error) {
      debugPrint('Joining the cup failed: $error');
    }
    if (!mounted) return;
    if (answer case (status: 'joined' || 'member', cupId: final cupId?)) {
      ref.invalidate(cupsProvider);
      context.goNamed('cup', pathParameters: {'cupId': cupId});
      return;
    }
    setState(() {
      _isSending = false;
      _cupAnswer = answer?.status;
    });
    if (answer == null) _showError(loc);
  }

  void _showError(AppLocalizations loc) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(loc.unknown_error_try_again)));

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(inviteProvider(widget.code));
    final invite = state.valueOrNull;
    final isSignedIn =
        ref.watch(authNotifierProvider).status == AuthStatus.authenticated;
    return AuthPage(
      title: loc.invites_landing_title,
      leading: homeButtonWithoutBack(context),
      children: [
        if (state.isLoading)
          const Center(child: CircularProgressIndicator())
        else if (state.hasError)
          MessageView(
            text: loc.invites_load_error,
            actionLabel: loc.common_retry,
            onAction: () => ref.invalidate(inviteProvider(widget.code)),
          )
        else if (invite == null)
          MessageView(
            text: loc.invites_invalid,
            actionLabel: loc.homeTab,
            onAction: () => context.go('/home'),
          )
        else ...[
          if (invite.cup case final cup?)
            TrophyPicture(cup.trophy, engraving: cup.name)
          else
            Center(child: ProfileAvatar(profile: invite.inviter, radius: 40)),
          Text(
            switch (invite.team) {
              null when invite.cup != null => loc.cups_landing_heading(
                invite.inviter.nickname,
                invite.cup!.name,
              ),
              null => loc.invites_landing_heading(invite.inviter.nickname),
              final team => loc.teams_landing_heading(
                invite.inviter.nickname,
                team.name,
              ),
            },
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (invite.team case final team?)
            Text(
              '${loc.teams_landing_size(team.members, team.maxMembers)} '
              '${loc.teams_intro}',
              textAlign: TextAlign.center,
            ),
          if (invite.cup case final cup?)
            Text(
              '${loc.cups_places(cup.players, cup.maxPlayers)} '
              '${loc.cups_intro}',
              textAlign: TextAlign.center,
            ),
          if (!isSignedIn)
            ..._guest(loc, invite)
          else if (invite.team != null)
            ..._teamMember(loc)
          else if (invite.cup != null)
            ..._cupPlayer(loc)
          else
            ..._member(loc, invite.inviter),
        ],
      ],
    );
  }

  List<Widget> _guest(AppLocalizations loc, Invite invite) => [
    Text(loc.invites_landing_text, textAlign: TextAlign.center),
    Text(
      invite.cup != null
          ? loc.cups_landing_guest
          : invite.team == null
          ? loc.invites_landing_request(invite.inviter.nickname)
          : loc.teams_landing_guest,
      textAlign: TextAlign.center,
    ),
    FilledButton(
      onPressed: () {
        ref.read(pendingInviteCodeProvider.notifier).state = widget.code;
        context.pushNamed('register');
      },
      child: Text(loc.homeGuestRegisterCta),
    ),
    OutlinedButton(
      onPressed: () {
        // Who has no account after all can go on to the registration there.
        ref.read(pendingInviteCodeProvider.notifier).state = widget.code;
        context.goNamed(
          'login',
          queryParameters: {'from': '/meghivo/${widget.code}'},
        );
      },
      child: Text(loc.homeGuestLoginCta),
    ),
    const LegalLinks(),
  ];

  List<Widget> _teamMember(AppLocalizations loc) {
    final answer = _teamAnswer;
    return [
      if (answer != null)
        Text(loc.teamRefusal(answer), textAlign: TextAlign.center),
      if (answer == 'in_team')
        FilledButton(
          onPressed: () => context.goNamed('team'),
          child: Text(loc.teams_title),
        )
      else
        FilledButton(
          onPressed: _isSending ? null : _join,
          child: Text(loc.teams_join),
        ),
      OutlinedButton(
        onPressed: () => context.go('/home'),
        child: Text(loc.teams_not_now),
      ),
    ];
  }

  List<Widget> _cupPlayer(AppLocalizations loc) => [
    if (_cupAnswer != null)
      Text(loc.cupRefusal(_cupAnswer), textAlign: TextAlign.center),
    FilledButton(
      onPressed: _isSending ? null : _joinCup,
      child: Text(loc.cups_join),
    ),
    OutlinedButton(
      onPressed: () => context.go('/home'),
      child: Text(loc.teams_not_now),
    ),
  ];

  List<Widget> _member(AppLocalizations loc, FriendProfile inviter) {
    final text = switch (_result) {
      null => loc.invites_landing_member,
      RedeemResult.requested => loc.invites_redeem_requested(inviter.nickname),
      RedeemResult.exists => loc.invites_redeem_exists,
      RedeemResult.self => loc.invites_redeem_self,
      RedeemResult.invalid => loc.invites_invalid,
      RedeemResult.rateLimited => loc.invites_redeem_rate_limited,
    };
    return [
      Text(text, textAlign: TextAlign.center),
      if (_result == null)
        FilledButton(
          onPressed: _isSending ? null : _redeem,
          child: Text(loc.invites_redeem),
        )
      else
        FilledButton(
          onPressed: () => context.pushNamed('friends'),
          child: Text(loc.invites_to_friends),
        ),
    ];
  }
}
