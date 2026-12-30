import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

void main() {
  late StateProvider<String?> user;
  late List<Completer<String>> loads;
  late AutoDisposeFutureProvider<String> data;
  late ProviderContainer container;

  setUp(() {
    user = StateProvider((_) => 'fox');
    loads = [];
    data = FutureProvider.autoDispose((ref) {
      ref.watch(currentUserIdProvider);
      ref.keepBetweenPages();
      loads.add(Completer());
      return loads.last.future;
    });
    container = ProviderContainer(
      overrides: [currentUserIdProvider.overrideWith((ref) => ref.watch(user))],
    );
  });
  tearDown(() => container.dispose());

  ProviderSubscription<AsyncValue<String>> open() =>
      container.listen(data, (_, _) {});

  Future<void> visit(WidgetTester tester, String answer) async {
    final page = open();
    await tester.pump(const Duration(milliseconds: 1));
    loads.last.complete(answer);
    await tester.pump(const Duration(milliseconds: 1));
    page.close();
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets('Coming back shows the last answer and loads a new one', (
    tester,
  ) async {
    await visit(tester, 'old');
    final page = open();
    expect(page.read().valueOrNull, 'old');
    await tester.pump(const Duration(milliseconds: 1));
    expect(loads, hasLength(2));
    expect(page.read().valueOrNull, 'old');
    loads.last.complete('new');
    await tester.pump(const Duration(milliseconds: 1));
    expect(page.read().requireValue, 'new');
    page.close();
    await tester.pump(const Duration(minutes: 6));
  });

  testWidgets('Rebuilding a widget does not load anything again', (
    tester,
  ) async {
    final page = open();
    await tester.pump(const Duration(milliseconds: 1));
    loads.last.complete('old');
    await tester.pump(const Duration(milliseconds: 1));
    page.close();
    final rebuilt = open();
    await tester.pump(const Duration(milliseconds: 1));
    expect(loads, hasLength(1));
    rebuilt.close();
    await tester.pump(const Duration(minutes: 6));
  });

  testWidgets('Nothing is kept for long', (tester) async {
    await visit(tester, 'old');
    await tester.pump(const Duration(minutes: 6));
    await tester.pump(const Duration(milliseconds: 1));
    expect(open().read().valueOrNull, null);
  });

  testWidgets('What an action made old is not shown again', (tester) async {
    await visit(tester, 'old');
    container.invalidate(data);
    await tester.pump(const Duration(milliseconds: 1));
    expect(open().read().valueOrNull, null);
  });

  testWidgets('The next user does not see the data of the last one', (
    tester,
  ) async {
    await visit(tester, 'of the fox');
    container.read(user.notifier).state = null;
    await tester.pump(const Duration(milliseconds: 1));
    container.read(user.notifier).state = 'bear';
    await tester.pump(const Duration(milliseconds: 1));
    expect(open().read().valueOrNull, null);
  });
}
