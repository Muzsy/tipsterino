import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/sign_up_wizard_screen.dart';
import 'package:tipsterino/src/features/auth/presentation/state/signup_wizard_provider.dart';
import 'package:tipsterino/src/features/invites/domain/invite.dart';
import 'package:tipsterino/src/features/invites/presentation/screens/invite_landing_screen.dart';
import 'package:tipsterino/src/features/invites/presentation/state/invites_providers.dart';

import '../support/fake_invites_repository.dart';

void main() {
  final loc = AppLocalizationsEn();
  const link = 'https://tipsterino.hu/meghivo/abcdefghij';
  late FakeInvitesRepository repository;
  late List<String> shared;
  late bool canShare;
  late List<String?> signUpCodes;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = FakeInvitesRepository();
    shared = [];
    canShare = true;
    signUpCodes = [];
  });

  Future<ProviderContainer> open(
    WidgetTester tester,
    String location, {
    AuthStatus status = AuthStatus.authenticated,
  }) async {
    tester.view.physicalSize = const Size(1800, 3000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: AuthViewState(status: status),
              autoListen: false,
            ),
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: true),
          ),
          invitesRepositoryProvider.overrideWithValue(repository),
          nicknameAvailabilityCheckerProvider.overrideWithValue(
            (_) async => true,
          ),
          shareTextProvider.overrideWithValue((text) async {
            if (!canShare) throw Exception('not supported');
            shared.add(text);
          }),
          signupSubmitterProvider.overrideWithValue(({
            required String email,
            required String password,
            required String nickname,
            required String avatarKey,
            required String? inviteCode,
          }) async {
            signUpCodes.add(inviteCode);
          }),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(TipsterinoApp)),
    );
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  test('the link leads to this website, from the app to the public one', () {
    expect(
      inviteLink('abc', isWeb: false),
      'https://tipsterino.hu/meghivo/abc',
    );
    expect(
      inviteLink(
        'abc',
        isWeb: true,
        base: Uri.parse('https://teszt.example/invite-friends?a=b'),
      ),
      'https://teszt.example/meghivo/abc',
    );
  });

  testWidgets('the own link can be shared, copied and replaced', (
    tester,
  ) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    await open(tester, '/invite-friends');
    expect(find.text(link), findsOneWidget);

    await tap(tester, loc.invites_share);
    expect(shared, [loc.invites_message(link)]);
    await tap(tester, loc.invites_copy);
    expect(copied, [link]);

    canShare = false;
    await tap(tester, loc.invites_share);
    expect(copied, [link, link], reason: 'copied where sharing is missing');

    await tap(tester, loc.invites_replace);
    await tap(tester, loc.invites_replace);
    expect(find.text(link), findsNothing);
    expect(
      find.text('https://tipsterino.hu/meghivo/kmnpqrstuv'),
      findsOneWidget,
    );
  });

  testWidgets('a guest signs up with the invite', (tester) async {
    final container = await open(
      tester,
      '/meghivo/abcdefghij',
      status: AuthStatus.unauthenticated,
    );
    expect(find.text(loc.invites_landing_heading('Zsófi')), findsOneWidget);
    await tap(tester, loc.homeGuestRegisterCta);
    expect(find.byType(SignUpWizardScreen), findsOneWidget);

    final wizard = container.read(signupWizardProvider.notifier)
      ..updateEmail('a@example.com')
      ..updatePassword('Abcdef1!')
      ..updateNickname('new_user');
    await tester.pump(const Duration(seconds: 1));
    wizard
      ..toggleAdult(true)
      ..toggleTermsAccepted(true)
      ..togglePrivacyAccepted(true);
    expect(await wizard.submitSignUp(), isTrue);
    expect(signUpCodes, ['abcdefghij']);
    expect(container.read(pendingInviteCodeProvider), isNull);
  });

  testWidgets('signing in leads back to the invite', (tester) async {
    await open(
      tester,
      '/auth/login?from=/meghivo/abcdefghij',
      status: AuthStatus.authenticated,
    );
    expect(find.byType(InviteLandingScreen), findsOneWidget);
  });

  testWidgets('a member gets the friend request', (tester) async {
    await open(tester, '/meghivo/abcdefghij');
    await tap(tester, loc.invites_redeem);
    expect(repository.redeemed, ['abcdefghij']);
    expect(find.text(loc.invites_redeem_requested('Zsófi')), findsOneWidget);
    expect(find.text(loc.invites_to_friends), findsOneWidget);
  });

  testWidgets('an own, a wrong and a failing invite are explained', (
    tester,
  ) async {
    repository.result = RedeemResult.self;
    await open(tester, '/meghivo/abcdefghij');
    await tap(tester, loc.invites_redeem);
    expect(find.text(loc.invites_redeem_self), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    repository.inviter = null;
    await open(tester, '/meghivo/wrong');
    expect(find.text(loc.invites_invalid), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    repository.fails = true;
    await open(tester, '/meghivo/abcdefghij');
    expect(find.text(loc.invites_load_error), findsOneWidget);
    repository
      ..fails = false
      ..inviter = FakeInvitesRepository().inviter;
    await tap(tester, loc.common_retry);
    expect(find.text(loc.invites_landing_heading('Zsófi')), findsOneWidget);
  });
}
