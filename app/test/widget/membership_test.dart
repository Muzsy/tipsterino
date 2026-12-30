import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/cups/cups.dart';
import 'package:tipsterino/src/features/gifts/gifts.dart';
import 'package:tipsterino/src/features/membership/membership.dart';

import '../support/fake_cups_repository.dart';
import '../support/fake_gifts_repository.dart';
import '../support/fake_membership_repository.dart';

void main() {
  final loc = AppLocalizationsEn();
  late FakeMembershipRepository membership;
  late List<Uri> opened;
  late int challengesPerDay;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    membership = FakeMembershipRepository();
    opened = [];
    challengesPerDay = 2;
  });

  Future<void> open(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: const AuthViewState(
                status: AuthStatus.authenticated,
              ),
              autoListen: false,
            ),
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          currentUserIdProvider.overrideWithValue('me'),
          appSettingsProvider.overrideWith(
            (_) async => AppSettings({
              'cups_enabled': 1,
              'play_tab_enabled': 1,
              'play_hub_enabled': 1,
              'challenges_per_day': challengesPerDay,
              'member_challenges_per_day': 10,
            }),
          ),
          cupsRepositoryProvider.overrideWithValue(FakeCupsRepository()),
          giftsRepositoryProvider.overrideWithValue(FakeGiftsRepository()),
          membershipRepositoryProvider.overrideWithValue(membership),
          openPaymentPageProvider.overrideWithValue(
            (address) async => opened.add(address),
          ),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  testWidgets('while it is off, nothing leads to it', (tester) async {
    membership.state = null;
    await open(tester, '/settings');
    expect(find.text(loc.membership_title), findsNothing);
    await open(tester, '/membership');
    expect(find.text(loc.membership_unavailable), findsOneWidget);
    await open(tester, '/cups/new');
    expect(find.text(loc.cups_members_only), findsNothing);
    await open(tester, '/cups');
    expect(find.text(loc.membership_for_members), findsNothing);
  });

  testWidgets('it is paid only after agreeing to the terms', (tester) async {
    await open(tester, '/settings');
    await tester.tap(find.text(loc.membership_title));
    await tester.pumpAndSettle();

    // Only what is switched on.
    expect(find.text(loc.membership_cups), findsOneWidget);
    expect(find.text(loc.membership_challenges), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text(loc.membership_free(2)), findsOneWidget);
    expect(find.text(loc.membership_shirt), findsNothing);
    // Nothing to choose while it is sold in Hungary only.
    expect(find.text(loc.membership_market('abroad')), findsNothing);
    expect(find.text(loc.membership_only_hungary), findsOneWidget);

    await tester.tap(find.text(loc.membership_interval('year')));
    await tester.pumpAndSettle();
    expect(find.text(loc.membership_renews('year')), findsOneWidget);
    await tester.tap(find.text(loc.membership_pay));
    await tester.pumpAndSettle();
    expect(opened, isEmpty);

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.membership_pay));
    await tester.pumpAndSettle();
    expect(membership.payments, [(BillingMarket.hu, BillingInterval.year)]);
    expect(opened, [Uri.parse('https://stripe.test/pay')]);
  });

  testWidgets('a buyer abroad sees the price of there', (tester) async {
    membership.state = const MembershipState(canBuyAbroad: true);
    await open(tester, '/membership');
    expect(find.textContaining('690'), findsOneWidget);
    await tester.tap(find.text(loc.membership_market('abroad')));
    await tester.pumpAndSettle();
    expect(find.text('€2.49'), findsOneWidget);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.membership_pay));
    await tester.pumpAndSettle();
    expect(membership.payments, [
      (BillingMarket.abroad, BillingInterval.month),
    ]);
  });

  testWidgets('says why it cannot be bought', (tester) async {
    membership.refusal = const MembershipRefused('already_member');
    await open(tester, '/membership');
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.membership_pay));
    await tester.pumpAndSettle();
    expect(find.text(loc.membership_error_member), findsOneWidget);
    expect(opened, isEmpty);
  });

  testWidgets('back from the payment the server is asked', (tester) async {
    await open(tester, '/membership?paid=1');
    // Stripe does not know about it yet.
    expect(find.text(loc.membership_processing), findsOneWidget);
    membership.stateAfterRefresh = MembershipState(
      membership: Membership(
        interval: BillingInterval.month,
        renewsAt: DateTime(2027, 2, 15),
      ),
    );
    await tester.tap(find.text(loc.common_retry));
    await tester.pumpAndSettle();
    expect(find.text(loc.membership_welcome), findsOneWidget);
    expect(
      find.text(loc.membership_renews_on('February 15, 2027')),
      findsOneWidget,
    );
  });

  testWidgets('a member can manage it, and withdraw in two steps', (
    tester,
  ) async {
    membership.state = MembershipState(
      membership: Membership(
        interval: BillingInterval.month,
        endsAt: DateTime(2027, 2, 15),
        isPaymentFailing: true,
        withdrawUntil: DateTime(2027, 1, 30),
      ),
    );
    await open(tester, '/membership');
    expect(find.text(loc.membership_payment_failed), findsOneWidget);
    expect(find.text(loc.membership_ends('February 15, 2027')), findsOneWidget);
    // Midnight belongs to the day before.
    expect(
      find.text(loc.membership_withdraw_info('January 29, 2027')),
      findsOneWidget,
    );
    await tester.tap(find.text(loc.membership_manage));
    await tester.pumpAndSettle();
    expect(opened, [Uri.parse('https://stripe.test/manage')]);

    await tester.tap(find.text(loc.membership_withdraw));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.membership_withdraw_keep));
    await tester.pumpAndSettle();
    expect(membership.withdrawals, 0);
    await tester.tap(find.text(loc.membership_withdraw));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.membership_withdraw_confirm));
    await tester.pumpAndSettle();
    expect(membership.withdrawals, 1);
    expect(find.text(loc.membership_withdrawn), findsOneWidget);
    expect(find.text(loc.membership_headline), findsOneWidget);
  });

  testWidgets('withdrawing right after the payment leads back to joining', (
    tester,
  ) async {
    membership.state = MembershipState(
      membership: Membership(
        interval: BillingInterval.month,
        renewsAt: DateTime(2027, 2, 15),
        withdrawUntil: DateTime(2027, 1, 30),
      ),
    );
    await open(tester, '/membership?paid=1');
    await tester.tap(find.text(loc.membership_withdraw));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.membership_withdraw_confirm));
    await tester.pumpAndSettle();

    expect(membership.withdrawals, 1);
    expect(find.text(loc.membership_processing), findsNothing);
    expect(find.text(loc.membership_headline), findsOneWidget);
    // Reloading the page must not bring it back either.
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    expect(router.routeInformationProvider.value.uri, Uri.parse('/membership'));
  });

  testWidgets('a member gets to what the membership gives', (tester) async {
    membership.state = MembershipState(
      membership: Membership(
        interval: BillingInterval.year,
        renewsAt: DateTime(2027, 12, 15),
      ),
    );
    // The server tells a member the raised limit.
    challengesPerDay = 10;
    await open(tester, '/membership');
    expect(find.text(loc.membership_challenges), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    // What is free matters only before joining.
    expect(find.text(loc.membership_free(10)), findsNothing);
    await tester.tap(find.text(loc.membership_cups));
    await tester.pumpAndSettle();
    expect(
      GoRouter.of(tester.element(find.byType(Scaffold).last)).state.uri.path,
      '/cups/new',
    );
  });

  testWidgets('without the right to withdraw it is not offered', (
    tester,
  ) async {
    membership.state = MembershipState(
      membership: Membership(
        interval: BillingInterval.year,
        renewsAt: DateTime(2027, 12, 15),
      ),
    );
    await open(tester, '/membership');
    expect(find.text(loc.membership_withdraw), findsNothing);
  });

  testWidgets('organising a cup leads to it', (tester) async {
    await open(tester, '/cups/new');
    expect(find.text(loc.cups_members_only), findsOneWidget);
    await tester.tap(find.text(loc.membership_open));
    await tester.pumpAndSettle();
    expect(find.text(loc.membership_headline), findsOneWidget);
  });

  testWidgets('the buttons that start a cup tell it beforehand', (
    tester,
  ) async {
    for (final location in ['/cups', '/play']) {
      await open(tester, location);
      expect(find.text(loc.membership_for_members), findsOneWidget);
      await tester.tap(find.text(loc.cups_new));
      await tester.pumpAndSettle();
      expect(find.text(loc.membership_headline), findsOneWidget);
    }
  });
}
