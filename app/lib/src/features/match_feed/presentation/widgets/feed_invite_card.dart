import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

/// For a user without friends, whose cards would only show the own tips.
class FeedInviteCard extends StatelessWidget {
  const FeedInviteCard({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(loc.feed_invite_title, style: textTheme.titleSmall),
            Text(loc.feed_invite_text),
            FilledButton(
              onPressed: () => context.pushNamed('inviteFriends'),
              child: Text(loc.invites_title),
            ),
          ],
        ),
      ),
    );
  }
}
