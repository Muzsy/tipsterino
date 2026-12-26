// Registration with an invite code against a running Supabase stack.
// Run by .github/workflows/ci_db.yml; locally:
//   ./scripts/flutter.sh test test/integration/invites_integration_test.dart
@Tags(['live-supabase'])
library;

import 'package:flutter_test/flutter_test.dart';

import '../support/live_supabase.dart';

void main() {
  test('registering with a code brings a friend request, a wrong code does not matter', () async {
    final runId = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final inviter = await LiveUser.register('inv_a_$runId');
    addTearDown(inviter.client.dispose);
    final code = await inviter.client.rpc<String>('get_invite_code');

    final guest = createLiveSupabaseClient();
    addTearDown(guest.dispose);
    final invite = await guest.rpc<Map<String, dynamic>>('get_invite', params: {'p_code': code});
    expect(invite['nickname'], 'inv_a_$runId');

    final invited = await LiveUser.register('inv_b_$runId', inviteCode: code);
    addTearDown(invited.client.dispose);
    final requests = await invited.client.from('friends').select('user_id, status');
    expect(requests, [
      {'user_id': inviter.id, 'status': 'pending'},
    ]);

    final other = await LiveUser.register('inv_c_$runId', inviteCode: 'nonsense');
    addTearDown(other.client.dispose);
    expect(await other.client.from('friends').select('user_id'), isEmpty);
  });
}
