// Confirming a registration on another device, against a running Supabase stack.
// Run by .github/workflows/ci_db.yml; locally:
//   ./scripts/flutter.sh test test/integration/email_confirmation_integration_test.dart
// Needs psql: the stack confirms every address at once, which is taken back here.
@Tags(['live-supabase'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_callback_provider.dart';

import '../support/live_database.dart';
import '../support/live_mail.dart';
import '../support/live_supabase.dart';
import '../support/memory_auth_storage.dart';

void main() {
  test('the link of the website works once, in any browser', () async {
    final runId = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final user = await LiveUser.register('confirm_$runId');
    addTearDown(user.client.dispose);
    final email = 'confirm_$runId@example.com';
    await runSql(
      "update auth.users set email_confirmed_at = null where id = '${user.id}'",
    );

    // The site_url of supabase/config.toml.
    const page = 'http://127.0.0.1:3000/auth/callback';
    await user.client.auth.resend(
      type: OtpType.signup,
      email: email,
      emailRedirectTo: page,
    );
    final link = await linkInEmail(email);
    expect(link.toString(), startsWith('$page?token_hash='));

    final other = createLiveSupabaseClient(storage: MemoryAuthStorage());
    addTearDown(other.dispose);
    final container = ProviderContainer(
      overrides: [
        supabaseConfigProvider.overrideWithValue(
          SupabaseConfiguration(isConfigured: true, client: other),
        ),
      ],
    );
    addTearDown(container.dispose);
    final open = container.read(authCallbackHandlerProvider);

    expect(await open(link), AuthCallbackStatus.success);
    expect(other.auth.currentUser?.id, user.id);
    expect(other.auth.currentUser?.emailConfirmedAt, isNotNull);

    expect(await open(link), AuthCallbackStatus.expired);
  });
}
