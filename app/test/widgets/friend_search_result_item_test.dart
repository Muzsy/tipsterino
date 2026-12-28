import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/friend_search_result_item.dart';

void main() {
  final loc = AppLocalizationsEn();

  Future<List<String>> tapButton(
    WidgetTester tester,
    FriendStatus status, {
    required bool isRequester,
  }) async {
    final calls = <String>[];
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: FriendSearchResultItem(
              result: FriendSearchResult(
                profile: const FriendProfile(id: 'other', nickname: 'other'),
                status: status,
                isRequester: isRequester,
              ),
              onSendRequest: () => calls.add('send'),
              onOpenProfile: () => calls.add('profile'),
              onAccept: () => calls.add('accept'),
              onWithdraw: () => calls.add('withdraw'),
              onOpenChat: () => calls.add('chat'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.byWidgetPredicate(
      (widget) => widget is IconButton || widget is FilledButton,
    );
    if (button.evaluate().isNotEmpty) await tester.tap(button);
    return calls;
  }

  testWidgets('rejected requester sees "request sent" and no button', (
    tester,
  ) async {
    expect(
      await tapButton(tester, FriendStatus.rejected, isRequester: true),
      isEmpty,
    );
    expect(find.text(loc.friends_status_request_sent), findsOneWidget);
  });

  testWidgets('a request can be accepted, withdrawn or answered later', (
    tester,
  ) async {
    expect(await tapButton(tester, FriendStatus.pending, isRequester: false), [
      'accept',
    ]);
    expect(await tapButton(tester, FriendStatus.pending, isRequester: true), [
      'withdraw',
    ]);
    expect(await tapButton(tester, FriendStatus.rejected, isRequester: false), [
      'send',
    ]);
    expect(await tapButton(tester, FriendStatus.accepted, isRequester: false), [
      'chat',
    ]);
  });
}
