import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/friend_search_result_item.dart';

void main() {
  testWidgets('rejected requester sees "request sent" and no add button', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: FriendSearchResultItem(
            result: const FriendSearchResult(
              profile: FriendProfile(id: 'other', nickname: 'other'),
              status: FriendStatus.rejected,
              isRequester: true,
            ),
            onSendRequest: () {},
            onOpenChat: null,
            onRemoveFriend: null,
          ),
        ),
      ),
    );

    final loc = await AppLocalizations.delegate.load(const Locale('en'));
    expect(find.text(loc.friends_status_request_sent), findsOneWidget);
    expect(find.byIcon(Icons.person_add_outlined), findsNothing);
  });
}
