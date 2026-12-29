import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../state/membership_providers.dart';

/// The way to the membership from where something of it is missing. Nothing for a
/// member, and while there is nothing to buy.
class MembershipButton extends ConsumerWidget {
  const MembershipButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(canJoinProvider)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: OutlinedButton.icon(
        onPressed: () => context.pushNamed('membership'),
        icon: const Icon(Icons.card_membership),
        label: Text(AppLocalizations.of(context)!.membership_open),
      ),
    );
  }
}
