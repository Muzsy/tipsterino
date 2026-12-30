import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/label_value_row.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/staff_user.dart';
import '../state/admin_providers.dart';
import '../widgets/decision_card.dart';
import '../widgets/decision_dialog.dart';
import '../widgets/staff_form_dialog.dart';
import '../widgets/staff_gate.dart';
import '../widgets/user_dialogs.dart';

/// One user for the staff: data, measures, and the decisions so far.
class AdminUserScreen extends ConsumerWidget {
  const AdminUserScreen({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => StaffGate(
    builder: (status) {
      final loc = AppLocalizations.of(context)!;
      return Scaffold(
        appBar: AppBar(title: Text(loc.admin_user_title)),
        body: ref
            .watch(staffUserProvider(userId))
            .when(
              skipLoadingOnReload: true,
              data: (user) => user == null
                  ? MessageView(text: loc.admin_user_gone)
                  : _UserView(user, isAdmin: status.isAdmin),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => MessageView.error(
                onRetry: () => ref.invalidate(staffUserProvider(userId)),
              ),
            ),
      );
    },
  );
}

class _UserView extends ConsumerWidget {
  const _UserView(this.user, {required this.isAdmin});

  final StaffUser user;
  final bool isAdmin;

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    Widget dialog, {
    String? doneMessage,
  }) async {
    final loc = AppLocalizations.of(context)!;
    final isDone = await openStaffForm(
      context,
      dialog,
      doneMessage: doneMessage ?? loc.admin_decision_done,
    );
    if (isDone && context.mounted) refreshStaffLists(ref);
  }

  Future<void> _setModerator(
    BuildContext context,
    WidgetRef ref, {
    required bool isModerator,
  }) => _open(
    context,
    ref,
    StaffFormDialog(
      title: isModerator
          ? AppLocalizations.of(context)!.admin_make_moderator
          : AppLocalizations.of(context)!.admin_remove_moderator,
      submitLabel: AppLocalizations.of(context)!.admin_setting_save,
      validate: () => null,
      submit: () async {
        await ref
            .read(adminRepositoryProvider)!
            .setModerator(user.profile.id, isModerator: isModerator);
        return null;
      },
      children: [
        if (isModerator)
          Text(AppLocalizations.of(context)!.admin_moderator_info),
      ],
    ),
    doneMessage: AppLocalizations.of(context)!.admin_setting_saved,
  );

  Future<void> _setTester(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    return _open(
      context,
      ref,
      StaffFormDialog(
        title: user.isTester ? loc.admin_remove_tester : loc.admin_make_tester,
        submitLabel: loc.admin_setting_save,
        validate: () => null,
        submit: () async {
          await ref
              .read(adminRepositoryProvider)!
              .setTester(user.profile.id, isTester: !user.isTester);
          return null;
        },
        children: [if (!user.isTester) Text(loc.admin_tester_info)],
      ),
      doneMessage: loc.admin_setting_saved,
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final router = GoRouter.of(context);
    final isDone = await openStaffForm(
      context,
      DeleteUserDialog(user: user.profile),
      doneMessage: AppLocalizations.of(context)!.admin_delete_user_done,
    );
    if (!isDone || !context.mounted) return;
    refreshStaffLists(ref);
    router.go('/admin');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final profile = user.profile;
    final suspendedUntil = user.suspendedUntil;
    final DecisionFilter filter = (userId: profile.id, isOnlyUnsent: false);
    final decisions = ref.watch(decisionsProvider(filter));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  spacing: 16,
                  children: [
                    ProfileAvatar(profile: profile, radius: 28),
                    Expanded(
                      child: SelectableText(
                        profile.nickname,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (user.isModerator)
                  LabelValueRow(loc.admin_user_role, loc.admin_role_moderator),
                if (user.isTester)
                  LabelValueRow(loc.admin_user_role, loc.admin_role_tester),
                if (user.isSuspended)
                  LabelValueRow(
                    loc.admin_suspended,
                    suspendedUntil == null
                        ? loc.admin_suspend_forever
                        : loc.admin_until(loc.dateTime(suspendedUntil)),
                    isStrong: true,
                  ),
                if (user.email case final email?)
                  LabelValueRow(
                    loc.admin_user_email,
                    user.isEmailConfirmed
                        ? email
                        : loc.admin_user_email_unconfirmed(email),
                  ),
                LabelValueRow(
                  loc.admin_user_registered,
                  loc.dateTime(user.createdAt),
                ),
                if (user.lastSignInAt case final time?)
                  LabelValueRow(
                    loc.admin_user_last_sign_in,
                    loc.dateTime(time),
                  ),
                if (user.balance case final balance?)
                  LabelValueRow(
                    loc.admin_user_balance,
                    [
                      loc.coins(balance),
                      if (user.points case final points?)
                        loc.shop_points(points),
                    ].join(' · '),
                  ),
                if (user.teamName case final team?)
                  LabelValueRow(
                    loc.admin_user_team,
                    user.isCaptain ? loc.admin_user_captain(team) : team,
                  ),
                LabelValueRow(
                  loc.admin_user_reports,
                  loc.admin_user_reports_count(user.reports, user.openReports),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (!user.canAct)
          Text(loc.admin_refusal_protected)
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: () => _open(
                  context,
                  ref,
                  DecisionDialog(
                    user: profile,
                    isAdmin: isAdmin,
                    isCaptain: user.isCaptain,
                  ),
                ),
                child: Text(loc.admin_decide),
              ),
              if (user.isSuspended)
                OutlinedButton(
                  onPressed: () =>
                      _open(context, ref, LiftSuspensionDialog(user: profile)),
                  child: Text(loc.admin_lift_suspension),
                ),
              if (isAdmin) ...[
                OutlinedButton(
                  onPressed: () =>
                      _open(context, ref, AdjustBalanceDialog(user: profile)),
                  child: Text(loc.admin_adjust_balance),
                ),
                OutlinedButton(
                  onPressed: () => _open(
                    context,
                    ref,
                    AdjustBalanceDialog(user: profile, isPoints: true),
                  ),
                  child: Text(loc.admin_adjust_points),
                ),
                OutlinedButton(
                  onPressed: () => _setModerator(
                    context,
                    ref,
                    isModerator: !user.isModerator,
                  ),
                  child: Text(
                    user.isModerator
                        ? loc.admin_remove_moderator
                        : loc.admin_make_moderator,
                  ),
                ),
                OutlinedButton(
                  onPressed: () => _setTester(context, ref),
                  child: Text(
                    user.isTester
                        ? loc.admin_remove_tester
                        : loc.admin_make_tester,
                  ),
                ),
                TextButton(
                  onPressed: () => _delete(context, ref),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  child: Text(loc.admin_delete_user),
                ),
              ],
            ],
          ),
        const SizedBox(height: 16),
        SectionTitle(loc.admin_tab_decisions),
        ...decisions.when(
          skipLoadingOnReload: true,
          data: (items) => items.isEmpty
              ? [Text(loc.admin_decisions_none)]
              : [
                  for (final decision in items)
                    DecisionCard(decision, showsUser: false),
                ],
          loading: () => const [Center(child: CircularProgressIndicator())],
          error: (_, _) => [
            LoadErrorCard(
              onRetry: () => ref.invalidate(decisionsProvider(filter)),
            ),
          ],
        ),
      ],
    );
  }
}
