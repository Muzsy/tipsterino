import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/gifts/gifts.dart';
import 'package:tipsterino/src/shared/widgets/legal_links.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../data/membership_repository.dart';
import '../../domain/membership.dart';
import '../membership_labels.dart';
import '../state/membership_providers.dart';
import 'member_benefits.dart';
import 'member_card.dart';

/// The own membership: until when it is paid, and how to change or end it.
class MemberView extends ConsumerStatefulWidget {
  const MemberView(
    this.membership, {
    super.key,
    required this.isNew,
    required this.onChanged,
  });

  final Membership membership;

  /// Paid just now.
  final bool isNew;

  /// After it ended here.
  final VoidCallback onChanged;

  @override
  ConsumerState<MemberView> createState() => _MemberViewState();
}

class _MemberViewState extends ConsumerState<MemberView> {
  bool _isBusy = false;

  Future<void> _run(Future<void> Function(MembershipRepository) action) async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isBusy = true);
    try {
      await action(ref.read(membershipRepositoryProvider)!);
    } catch (error) {
      debugPrint('Changing the membership failed: $error');
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(loc.membershipError(error))));
    }
    if (mounted) setState(() => _isBusy = false);
  }

  Future<void> _withdraw() async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final isSure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(loc.membership_withdraw_title),
        content: Text(loc.membership_withdraw_body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(loc.membership_withdraw_keep),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(loc.membership_withdraw_confirm),
          ),
        ],
      ),
    );
    if (isSure != true || !mounted) return;
    await _run((repository) async {
      await repository.withdraw();
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(loc.membership_withdrawn)));
      if (mounted) widget.onChanged();
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final Membership(:renewsAt, :endsAt, :withdrawUntil) = widget.membership;
    final months = ref
        .watch(clubMonthsProvider(ref.watch(currentUserIdProvider) ?? ''))
        .valueOrNull;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        MemberCard(
          months: months ?? 1,
          isNew: widget.isNew,
          title: widget.isNew ? loc.membership_welcome : loc.membership_member,
          lines: [
            loc.membership_interval(widget.membership.interval.name),
            if (endsAt != null)
              loc.membership_ends(loc.longDay(endsAt))
            else if (renewsAt != null)
              loc.membership_renews_on(loc.longDay(renewsAt)),
          ],
        ),
        const SizedBox(height: 16),
        if (widget.membership.isPaymentFailing)
          PictureRow(
            picture: 'assets/play/yellow_card.svg',
            text: loc.membership_payment_failed,
          ),
        Text(loc.membership_manage_info),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _isBusy
              ? null
              : () {
                  final open = ref.read(openPaymentPageProvider);
                  _run(
                    (repository) async => open(
                      await repository.openManagement(locale: loc.localeName),
                    ),
                  );
                },
          child: Text(loc.membership_manage),
        ),
        if (withdrawUntil != null) ...[
          const SizedBox(height: 16),
          SectionTitle(loc.membership_withdraw_section),
          Text(
            loc.membership_withdraw_info(
              // The end is midnight, so the last day is the one before it.
              loc.longDay(withdrawUntil.subtract(const Duration(minutes: 1))),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _isBusy ? null : _withdraw,
            child: Text(loc.membership_withdraw),
          ),
        ],
        const SizedBox(height: 16),
        SectionTitle(loc.membership_yours),
        const MemberBenefits(isMember: true),
        const SizedBox(height: 8),
        const LegalLinks(),
      ],
    );
  }
}
