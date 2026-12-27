import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

import '../../domain/staff_decision.dart';
import '../admin_labels.dart';
import '../state/admin_providers.dart';

/// A decision, and the email about it while that is not sent yet.
class DecisionCard extends ConsumerWidget {
  const DecisionCard(this.decision, {super.key, this.showsUser = true});

  final StaffDecision decision;
  final bool showsUser;

  Future<void> _write(BuildContext context, String email) async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    // Uri(queryParameters: ...) would write spaces as plus signs.
    final address = Uri.parse(
      'mailto:${Uri.encodeComponent(email)}'
      '?subject=${Uri.encodeComponent(loc.admin_email_subject)}'
      '&body=${Uri.encodeComponent(loc.decisionEmail(decision))}',
    );
    var isOpened = false;
    try {
      isOpened = await launchUrl(address);
    } catch (_) {
      // The device has no app for emails.
    }
    if (!isOpened) {
      messenger.showSnackBar(SnackBar(content: Text(loc.admin_email_no_app)));
    }
  }

  Future<void> _copy(BuildContext context) async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: loc.decisionEmail(decision)));
    messenger.showSnackBar(SnackBar(content: Text(loc.admin_email_copied)));
  }

  Future<void> _markSent(BuildContext context, WidgetRef ref) async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(adminRepositoryProvider)!.markNotified(decision.id);
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(loc.unknown_error_try_again)),
      );
    }
    if (context.mounted) refreshStaffLists(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final email = decision.email;
    final notifiedAt = decision.notifiedAt;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(
              [loc.dateTime(decision.createdAt), ?decision.staff].join(' · '),
              style: textTheme.bodySmall,
            ),
            if (showsUser)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => context.pushNamed(
                    'adminUser',
                    pathParameters: {'userId': decision.user.id},
                  ),
                  child: Text(decision.user.nickname),
                ),
              ),
            for (final action in loc.decisionActions(decision))
              Text(action, style: textTheme.titleSmall),
            Text(loc.admin_decision_reason(decision.reason)),
            if (notifiedAt != null)
              Text(
                loc.admin_email_sent_at(loc.dateTime(notifiedAt)),
                style: textTheme.bodySmall,
              )
            else if (email == null)
              Text(loc.admin_email_waiting, style: textTheme.bodySmall)
            else ...[
              SelectableText(loc.admin_email_to(email)),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: () => _write(context, email),
                    child: Text(loc.admin_email_write),
                  ),
                  OutlinedButton(
                    onPressed: () => _markSent(context, ref),
                    child: Text(loc.admin_email_mark_sent),
                  ),
                  TextButton(
                    onPressed: () => _copy(context),
                    child: Text(loc.admin_email_copy),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
