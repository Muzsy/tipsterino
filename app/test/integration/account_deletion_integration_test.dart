// Account deletion against a running Supabase stack.
// Run by .github/workflows/ci_db.yml; locally:
//   ./scripts/flutter.sh test test/integration/account_deletion_integration_test.dart
@Tags(['live-supabase'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/features/auth/data/account_repository.dart';

import '../support/live_supabase.dart';

void main() {
  test('only the right password deletes the account', () async {
    final runId = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final nickname = 'delete_$runId';
    final user = await LiveUser.register(nickname);
    addTearDown(user.client.dispose);
    final repository = SupabaseAccountRepository(user.client);

    expect(
      await repository.deleteAccount('WrongP@ss1'),
      DeleteAccountResult.wrongPassword,
    );
    expect(
      await repository.deleteAccount('ValidP@ss1'),
      DeleteAccountResult.deleted,
    );

    await expectLater(
      user.client.auth.signInWithPassword(
        email: '$nickname@example.com',
        password: 'ValidP@ss1',
      ),
      throwsA(
        isA<AuthException>().having(
          (error) => error.code,
          'code',
          'invalid_credentials',
        ),
      ),
    );

    // The same nickname and address can be registered again.
    final next = await LiveUser.register(nickname);
    addTearDown(next.client.dispose);
    expect(next.id, isNot(user.id));
  });
}
