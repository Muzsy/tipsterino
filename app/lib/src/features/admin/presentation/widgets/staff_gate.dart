import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';

import '../../domain/staff_status.dart';
import '../state/admin_providers.dart';

/// Shows a page of the admin area to the staff, and leads everybody else to the
/// front page. The data is protected by the server, not by this.
class StaffGate extends ConsumerWidget {
  const StaffGate({super.key, required this.builder});

  final Widget Function(StaffStatus status) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(staffStatusProvider);
    final value = status.valueOrNull;
    if (value != null && value.isStaff) return builder(value);

    if (value != null && !status.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/home');
      });
    }
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(),
      body: status.hasError && !status.isLoading
          ? MessageView(
              text: loc.unknown_error_try_again,
              actionLabel: loc.common_retry,
              onAction: () => ref.invalidate(staffStatusProvider),
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}
