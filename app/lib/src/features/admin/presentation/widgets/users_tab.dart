import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

import '../../data/admin_repository.dart';
import '../state/admin_providers.dart';
import 'staff_list.dart';

class UsersTab extends ConsumerStatefulWidget {
  const UsersTab({super.key, required this.isAdmin});

  final bool isAdmin;

  @override
  ConsumerState<UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends ConsumerState<UsersTab> {
  static const _typingPause = Duration(milliseconds: 400);

  Timer? _timer;
  String _query = '';
  bool _isOnlySuspended = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _search(String text) {
    _timer?.cancel();
    _timer = Timer(_typingPause, () => setState(() => _query = text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final users = ref.watch(
      staffUsersProvider((query: _query, isOnlySuspended: _isOnlySuspended)),
    );
    final isCut =
        (users.valueOrNull?.length ?? 0) >= AdminRepository.userListLimit;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              TextField(
                onChanged: _search,
                autocorrect: false,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  labelText: widget.isAdmin
                      ? loc.admin_users_search
                      : loc.admin_nickname,
                ),
              ),
              FilterChip(
                label: Text(loc.admin_users_suspended),
                selected: _isOnlySuspended,
                onSelected: (value) => setState(() => _isOnlySuspended = value),
              ),
              if (isCut) Text(loc.admin_users_cut),
            ],
          ),
        ),
        Expanded(
          child: StaffList(
            items: users,
            emptyText: loc.admin_users_none,
            onRefresh: () => refreshStaffLists(ref),
            itemBuilder: (user) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ProfileAvatar(profile: user.profile),
              title: Text(user.profile.nickname),
              subtitle: Text(
                [
                  loc.admin_registered(loc.dateTime(user.createdAt)),
                  if (user.isStaff) loc.admin_staff,
                  if (user.isSuspended) loc.admin_suspended,
                  if (user.openReports > 0)
                    loc.admin_open_reports(user.openReports),
                ].join(' · '),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.pushNamed(
                'adminUser',
                pathParameters: {'userId': user.profile.id},
              ),
            ),
          ),
        ),
      ],
    );
  }
}
