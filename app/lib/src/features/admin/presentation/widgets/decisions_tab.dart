import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../state/admin_providers.dart';
import 'decision_card.dart';
import 'staff_list.dart';

class DecisionsTab extends ConsumerStatefulWidget {
  const DecisionsTab({super.key});

  @override
  ConsumerState<DecisionsTab> createState() => _DecisionsTabState();
}

class _DecisionsTabState extends ConsumerState<DecisionsTab> {
  bool _isOnlyUnsent = false;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilterChip(
              label: Text(loc.admin_decisions_unsent),
              selected: _isOnlyUnsent,
              onSelected: (value) => setState(() => _isOnlyUnsent = value),
            ),
          ),
        ),
        Expanded(
          child: StaffList(
            items: ref.watch(
              decisionsProvider((userId: null, isOnlyUnsent: _isOnlyUnsent)),
            ),
            emptyText: _isOnlyUnsent
                ? loc.admin_decisions_none_unsent
                : loc.admin_decisions_none,
            onRefresh: () => refreshStaffLists(ref),
            itemBuilder: DecisionCard.new,
          ),
        ),
      ],
    );
  }
}
