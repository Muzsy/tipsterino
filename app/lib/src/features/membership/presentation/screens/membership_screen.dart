import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/gifts/gifts.dart';

import '../../domain/membership.dart';
import '../state/membership_providers.dart';
import '../widgets/join_view.dart';
import '../widgets/member_view.dart';
import '../widgets/robot_message.dart';

/// Joining the club, or the own membership.
class MembershipScreen extends ConsumerStatefulWidget {
  const MembershipScreen({super.key, this.hasPaid = false});

  /// Back from the payment page.
  final bool hasPaid;

  @override
  ConsumerState<MembershipScreen> createState() => _MembershipScreenState();
}

class _MembershipScreenState extends ConsumerState<MembershipScreen> {
  late bool _isChecking = widget.hasPaid;

  @override
  void initState() {
    super.initState();
    if (widget.hasPaid) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    }
  }

  /// Does not wait until the news of Stripe arrives by itself.
  Future<void> _check() async {
    setState(() => _isChecking = true);
    try {
      await ref.read(membershipRepositoryProvider)?.refresh();
      if (!mounted) return;
      _reload();
      await ref.read(membershipProvider.future);
    } catch (error) {
      debugPrint('Checking the payment failed: $error');
    }
    if (mounted) setState(() => _isChecking = false);
  }

  /// With everything that a membership changes.
  void _reload() => ref
    ..invalidate(membershipProvider)
    ..invalidate(appSettingsProvider)
    ..invalidate(myGiftsProvider)
    ..invalidate(clubMonthsProvider(ref.read(currentUserIdProvider) ?? ''));

  /// The payment is over, so its address must not call it "being processed".
  void _onEnded() {
    _reload();
    if (widget.hasPaid) context.go('/membership');
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(membershipProvider);
    return Scaffold(
      appBar: AppBar(title: Text(loc.membership_title)),
      body: _isChecking || state.isLoading && !state.hasValue
          ? const Center(child: CircularProgressIndicator())
          : state.hasError
          ? MessageView(
              text: loc.membership_load_error,
              actionLabel: loc.common_retry,
              onAction: () => ref.invalidate(membershipProvider),
            )
          : switch (state.valueOrNull) {
              null => RobotMessage(text: loc.membership_unavailable),
              MembershipState(:final membership?) => MemberView(
                membership,
                isNew: widget.hasPaid,
                onChanged: _onEnded,
              ),
              _ when widget.hasPaid => RobotMessage(
                text: loc.membership_processing,
                actionLabel: loc.common_retry,
                onAction: _check,
              ),
              MembershipState(:final canBuyAbroad) => JoinView(
                canBuyAbroad: canBuyAbroad,
              ),
            },
    );
  }
}
