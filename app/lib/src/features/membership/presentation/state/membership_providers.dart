import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/membership_repository.dart';
import '../../domain/membership.dart';

/// Null when Supabase is not configured or nobody is signed in.
final membershipRepositoryProvider = Provider<MembershipRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseMembershipRepository(client);
});

/// Null while it is switched off for the user. It does not look at the switch
/// itself: a member has to be able to cancel even after it was switched off.
final membershipProvider = FutureProvider.autoDispose<MembershipState?>(
  (ref) async => ref.watch(membershipRepositoryProvider)?.fetch(),
);

/// Whether the user could get more with a membership. False while not known.
final canJoinProvider = Provider.autoDispose<bool>((ref) {
  final state = ref.watch(membershipProvider).valueOrNull;
  return state != null && state.membership == null;
});

final membershipPricesProvider =
    FutureProvider.autoDispose<Map<BillingMarket, List<MembershipPrice>>>(
      (ref) async =>
          await ref.watch(membershipRepositoryProvider)?.fetchPrices() ??
          const {},
    );

/// Leaves for a page of Stripe, which leads back to the app. On the web in the
/// same tab: a new one would be blocked, because the address comes too late.
final openPaymentPageProvider = Provider<Future<void> Function(Uri)>(
  (ref) => (address) async {
    final isOpen = await launchUrl(
      address,
      mode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
      webOnlyWindowName: '_self',
    );
    if (!isOpen) throw StateError('The payment page did not open');
  },
);
