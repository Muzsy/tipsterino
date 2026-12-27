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
import 'package:tipsterino/src/features/badges/data/badges_repository.dart';
import 'package:tipsterino/src/features/badges/domain/badge.dart';
import 'package:tipsterino/src/features/badges/presentation/state/badges_providers.dart';
import 'package:tipsterino/src/features/profile/domain/user_profile.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/safety/presentation/safety_providers.dart';

import '../support/fake_profile_repository.dart';
import '../support/fake_safety_repository.dart';

Map<String, dynamic> _badge(String code, int progress, int threshold) => {
  'code': code,
  'threshold': threshold,
  'progress': progress,
  'xp': 50,
  'earned_at': progress == threshold ? '2026-12-27T10:00:00+00:00' : null,
};

class _FakeBadges implements BadgesRepository {
  List<Map<String, dynamic>>? badges = [];
  bool fails = false;
  final requested = <String?>[];

  @override
  Future<List<UserBadge>?> fetch(String? userId) async {
    requested.add(userId);
    if (fails) throw Exception('offline');
    return badges == null ? null : UserBadge.listFrom(badges!);
  }
}

void main() {
  final loc = AppLocalizationsEn();
  late _FakeBadges badges;
  late FakeProfileRepository profiles;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    badges = _FakeBadges()
      ..badges = [
        _badge('first_hit', 1, 1),
        _badge('hits_25', 4, 25),
        _badge('from_the_future', 1, 2),
      ];
    profiles = FakeProfileRepository(testProfile());
  });

  Future<void> open(
    WidgetTester tester,
    String location, {
    bool isEnabled = true,
  }) async {
    tester.view.physicalSize = const Size(1200, 4500);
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
          appSettingsProvider.overrideWith(
            (_) async => AppSettings({'badges_enabled': isEnabled ? 1 : 0}),
          ),
          profileRepositoryProvider.overrideWithValue(profiles),
          safetyRepositoryProvider.overrideWithValue(FakeSafetyRepository()),
          badgesRepositoryProvider.overrideWithValue(badges),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  testWidgets('own profile: earned and missing badges, details on a tap', (
    tester,
  ) async {
    await open(tester, '/profile');
    expect(badges.requested, [null]);
    expect(find.text(loc.badges_title), findsOneWidget);
    expect(find.text(loc.badge_first_hit), findsOneWidget);
    expect(find.text('1/1'), findsNothing);
    expect(find.text('4/25'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);

    await tester.tap(find.text(loc.badge_hits_25));
    await tester.pumpAndSettle();
    expect(find.text(loc.badge_hits_description(25)), findsOneWidget);
    expect(find.text(loc.badges_xp(50)), findsOneWidget);
  });

  testWidgets('the profile of another user asks for their badges', (
    tester,
  ) async {
    profiles.profile = testProfile(id: 'u1', relation: ProfileRelation.none);
    badges.badges = [_badge('comeback', 3, 3)];
    await open(tester, '/users/u1');
    expect(badges.requested, ['u1']);
    expect(find.text(loc.badge_comeback), findsOneWidget);
  });

  testWidgets('hidden while switched off or kept private', (tester) async {
    await open(tester, '/profile', isEnabled: false);
    expect(badges.requested, isEmpty);
    expect(find.text(loc.badges_title), findsNothing);

    badges.badges = null;
    await tester.pumpWidget(const SizedBox());
    await open(tester, '/profile');
    expect(find.text(loc.badges_title), findsNothing);
  });

  testWidgets('a failed load can be repeated', (tester) async {
    badges.fails = true;
    await open(tester, '/profile');
    expect(find.text(loc.badges_load_error), findsOneWidget);
    badges.fails = false;
    await tester.tap(
      find.descendant(
        of: find.ancestor(
          of: find.text(loc.badges_load_error),
          matching: find.byType(Card),
        ),
        matching: find.text(loc.common_retry),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(loc.badges_title), findsOneWidget);
  });
}
