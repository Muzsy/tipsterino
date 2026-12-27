import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';

/// A list from the server: loading, failed, empty, or its rows.
class StaffList<T> extends StatelessWidget {
  const StaffList({
    super.key,
    required this.items,
    required this.emptyText,
    required this.onRefresh,
    required this.itemBuilder,
  });

  final AsyncValue<List<T>> items;
  final String emptyText;
  final VoidCallback onRefresh;
  final Widget Function(T item) itemBuilder;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return items.when(
      skipLoadingOnReload: true,
      data: (items) => items.isEmpty
          ? MessageView(
              text: emptyText,
              actionLabel: loc.admin_refresh,
              onAction: onRefresh,
            )
          : RefreshIndicator(
              onRefresh: () async => onRefresh(),
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: items.length,
                itemBuilder: (_, index) => itemBuilder(items[index]),
              ),
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => MessageView(
        text: loc.unknown_error_try_again,
        actionLabel: loc.common_retry,
        onAction: onRefresh,
      ),
    );
  }
}
