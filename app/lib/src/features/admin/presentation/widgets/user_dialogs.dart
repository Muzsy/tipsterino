import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

import '../../domain/staff_decision.dart';
import '../state/admin_providers.dart';
import 'staff_form_dialog.dart';

/// Lifts the suspension of [user], with a reason.
class LiftSuspensionDialog extends ConsumerStatefulWidget {
  const LiftSuspensionDialog({super.key, required this.user});

  final FriendProfile user;

  @override
  ConsumerState<LiftSuspensionDialog> createState() =>
      _LiftSuspensionDialogState();
}

class _LiftSuspensionDialogState extends ConsumerState<LiftSuspensionDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return StaffFormDialog(
      title: loc.admin_lift_suspension,
      submitLabel: loc.admin_lift_suspension,
      validate: () =>
          _reason.text.trim().isEmpty ? loc.admin_reason_missing : null,
      submit: () => ref
          .read(adminRepositoryProvider)!
          .decide(
            DecisionRequest(
              userId: widget.user.id,
              actions: const {StaffAction.liftSuspension},
              reason: _reason.text.trim(),
            ),
          ),
      children: [
        TextField(
          controller: _reason,
          maxLength: 500,
          decoration: InputDecoration(labelText: loc.admin_reason),
        ),
      ],
    );
  }
}

/// Adds to the TippCoins of [user], or takes away from them. With [isPoints] the
/// same for the points of the shop.
class AdjustBalanceDialog extends ConsumerStatefulWidget {
  const AdjustBalanceDialog({
    super.key,
    required this.user,
    this.isPoints = false,
  });

  final FriendProfile user;
  final bool isPoints;

  @override
  ConsumerState<AdjustBalanceDialog> createState() =>
      _AdjustBalanceDialogState();
}

class _AdjustBalanceDialogState extends ConsumerState<AdjustBalanceDialog> {
  /// Against typing mistakes. A shop item costs a few dozen points at most.
  int get _maxAmount => widget.isPoints ? 1000 : 1000000;

  final _amount = TextEditingController();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  /// Chosen on a button, because the number keyboard of the iPhone has no minus.
  bool _isCredit = true;

  int? get _value => int.tryParse(_amount.text.trim());

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final isPoints = widget.isPoints;
    return StaffFormDialog(
      title: isPoints ? loc.admin_adjust_points : loc.admin_adjust_balance,
      submitLabel: _isCredit ? loc.admin_adjust_credit : loc.admin_adjust_debit,
      validate: () {
        final value = _value;
        if (value == null || value <= 0 || value > _maxAmount) {
          return isPoints
              ? loc.admin_adjust_points_invalid(_maxAmount)
              : loc.admin_adjust_balance_invalid;
        }
        return _reason.text.trim().isEmpty ? loc.admin_reason_missing : null;
      },
      submit: () => ref
          .read(adminRepositoryProvider)!
          .decide(
            DecisionRequest(
              userId: widget.user.id,
              actions: {
                isPoints ? StaffAction.adjustPoints : StaffAction.adjustBalance,
              },
              reason: _reason.text.trim(),
              amount: _isCredit ? _value! : -_value!,
            ),
          ),
      children: [
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: true, label: Text(loc.admin_adjust_credit)),
            ButtonSegment(value: false, label: Text(loc.admin_adjust_debit)),
          ],
          selected: {_isCredit},
          onSelectionChanged: (selection) =>
              setState(() => _isCredit = selection.single),
        ),
        TextField(
          controller: _amount,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: isPoints
                ? loc.admin_adjust_points_amount
                : loc.admin_adjust_balance_amount,
          ),
        ),
        TextField(
          controller: _reason,
          maxLength: 500,
          decoration: InputDecoration(
            labelText: loc.admin_reason,
            helperText: isPoints
                ? loc.admin_adjust_points_reason_info
                : loc.admin_adjust_balance_reason_info,
            helperMaxLines: 10,
          ),
        ),
      ],
    );
  }
}

/// Deletes the account of [user] after their nickname was typed in.
class DeleteUserDialog extends ConsumerStatefulWidget {
  const DeleteUserDialog({super.key, required this.user});

  final FriendProfile user;

  @override
  ConsumerState<DeleteUserDialog> createState() => _DeleteUserDialogState();
}

class _DeleteUserDialogState extends ConsumerState<DeleteUserDialog> {
  final _nickname = TextEditingController();

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return StaffFormDialog(
      title: loc.admin_delete_user,
      submitLabel: loc.admin_delete_user_submit,
      validate: () =>
          _nickname.text.trim().toLowerCase() == widget.user.nickname
          ? null
          : loc.admin_refusal_wrong_name,
      submit: () => ref
          .read(adminRepositoryProvider)!
          .deleteUser(widget.user.id, nickname: _nickname.text.trim()),
      children: [
        Text(loc.admin_delete_user_info(widget.user.nickname)),
        TextField(
          controller: _nickname,
          autocorrect: false,
          decoration: InputDecoration(labelText: loc.admin_nickname),
        ),
      ],
    );
  }
}
