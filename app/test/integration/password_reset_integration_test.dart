// Password reset from the request to signing in with the new password, against
// a running Supabase stack. Run by .github/workflows/ci_db.yml; locally:
//   ./scripts/flutter.sh test test/integration/password_reset_integration_test.dart
// The mail server of the stack is expected at http://127.0.0.1:54324; pass
// --dart-define=MAIL_URL=... if it is elsewhere.
@Tags(['live-supabase'])
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/features/auth/data/password_reset_repository.dart';

import '../support/live_supabase.dart';
import '../support/memory_auth_storage.dart';

const _mailUrl = String.fromEnvironment(
  'MAIL_URL',
  defaultValue: 'http://127.0.0.1:54324',
);

/// Waits for the reset email and returns the link in it.
Future<Uri> _linkInEmail(String address) async {
  for (var attempt = 0; attempt < 20; attempt++) {
    final list = await http.get(
      Uri.parse(
        '$_mailUrl/api/v1/search',
      ).replace(queryParameters: {'query': 'to:$address'}),
    );
    final messages = (jsonDecode(list.body) as Map)['messages'] as List;
    if (messages.isNotEmpty) {
      final id = (messages.first as Map)['ID'];
      final message = await http.get(Uri.parse('$_mailUrl/api/v1/message/$id'));
      final html = (jsonDecode(message.body) as Map)['HTML'] as String;
      final href = RegExp('href="([^"]+)"').firstMatch(html)!.group(1)!;
      return Uri.parse(href.replaceAll('&amp;', '&'));
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
  fail('No reset email in 10 s');
}

/// Follows the link like a browser does, up to the address that opens the app.
Future<Uri> _appLink(Uri link) async {
  final client = http.Client();
  addTearDown(client.close);
  final response = await client.send(
    http.Request('GET', link)..followRedirects = false,
  );
  return Uri.parse(response.headers['location']!);
}

void main() {
  test('a forgotten password can be replaced once per link', () async {
    final runId = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final user = await LiveUser.register('reset_$runId');
    addTearDown(user.client.dispose);
    final email = 'reset_$runId@example.com';

    final phone = createLiveSupabaseClient(storage: MemoryAuthStorage());
    addTearDown(phone.dispose);
    final repository = SupabasePasswordResetRepository(phone.auth);

    await repository.requestLink('nobody_$runId@example.com');
    await repository.requestLink(email);

    final link = await _linkInEmail(email);
    final appLink = await _appLink(link);
    expect(appLink.toString(), startsWith('$passwordResetRedirectUri?'));

    await repository.openLink(appLink);
    expect(phone.auth.currentUser?.id, user.id);

    await expectLater(
      repository.setPassword('ValidP@ss1'),
      throwsA(
        isA<PasswordResetException>().having(
          (e) => e.failure,
          'failure',
          PasswordResetFailure.samePassword,
        ),
      ),
    );
    await repository.setPassword('NewValidP@ss2');

    // The old password and the sessions made with it are gone.
    final other = createLiveSupabaseClient();
    addTearDown(other.dispose);
    await expectLater(
      other.auth.signInWithPassword(email: email, password: 'ValidP@ss1'),
      throwsA(isA<AuthException>()),
    );
    await expectLater(
      user.client.auth.refreshSession(),
      throwsA(isA<AuthException>()),
    );
    final signIn = await other.auth.signInWithPassword(
      email: email,
      password: 'NewValidP@ss2',
    );
    expect(signIn.user?.id, user.id);

    // Used links lead back to the app with an error.
    await expectLater(
      repository.openLink(await _appLink(link)),
      throwsA(
        isA<PasswordResetException>().having(
          (e) => e.failure,
          'failure',
          PasswordResetFailure.linkExpired,
        ),
      ),
    );
  });

  test('a link requested on the website works in another browser', () async {
    final runId = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final user = await LiveUser.register('webreset_$runId');
    addTearDown(user.client.dispose);
    final email = 'webreset_$runId@example.com';

    // The site_url of supabase/config.toml.
    const page = 'http://127.0.0.1:3000/auth/callback/reset';
    final browser = createLiveSupabaseClient(storage: MemoryAuthStorage());
    addTearDown(browser.dispose);
    await browser.auth.resetPasswordForEmail(email, redirectTo: page);

    final link = await _linkInEmail(email);
    expect(link.toString(), startsWith('$page?token_hash='));

    final other = createLiveSupabaseClient(storage: MemoryAuthStorage());
    addTearDown(other.dispose);
    final repository = SupabasePasswordResetRepository(other.auth);
    await repository.openLink(link);
    expect(other.auth.currentUser?.id, user.id);
    await repository.setPassword('NewValidP@ss2');

    await expectLater(
      repository.openLink(link),
      throwsA(
        isA<PasswordResetException>().having(
          (e) => e.failure,
          'failure',
          PasswordResetFailure.linkExpired,
        ),
      ),
    );
  });
}
