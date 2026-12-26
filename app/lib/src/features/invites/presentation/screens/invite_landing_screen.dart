import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/auth/presentation/widgets/auth_page.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/shared/widgets/home_button.dart';
import 'package:tipsterino/src/shared/widgets/legal_links.dart';

import '../../domain/invite.dart';
import '../state/invites_providers.dart';

/// What an invite link opens. A guest can sign up with it, a member gets the
/// friend request right away.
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
    if (result != null) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(loc.unknown_error_try_again)));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(inviterProvider(widget.code));
    final inviter = state.valueOrNull;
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
            onAction: () => ref.invalidate(inviterProvider(widget.code)),
          )
        else if (inviter == null)
          MessageView(
            text: loc.invites_invalid,
            actionLabel: loc.homeTab,
            onAction: () => context.go('/home'),
          )
        else ...[
          Center(child: ProfileAvatar(profile: inviter, radius: 40)),
          Text(
            loc.invites_landing_heading(inviter.nickname),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (isSignedIn) ..._member(loc, inviter) else ..._guest(loc, inviter),
        ],
      ],
    );
  }

  List<Widget> _guest(AppLocalizations loc, FriendProfile inviter) => [
    Text(loc.invites_landing_text, textAlign: TextAlign.center),
    Text(
      loc.invites_landing_request(inviter.nickname),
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
