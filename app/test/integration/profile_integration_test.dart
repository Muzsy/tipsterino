// Profiles and the privacy switch against a running Supabase stack.
// Run by .github/workflows/ci_db.yml; locally:
//   ./scripts/flutter.sh test test/integration/profile_integration_test.dart
@Tags(['live-supabase'])
library;

import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/features/events/data/user_events_repository.dart';
import 'package:tipsterino/src/features/profile/data/profile_repository.dart';
import 'package:tipsterino/src/features/profile/domain/user_profile.dart';

import '../support/live_supabase.dart';

void main() {
  test('own changes are seen by others, private statistics are not', () async {
    final runId = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final me = await LiveUser.register('prof_a_$runId');
    addTearDown(me.client.dispose);
    final other = await LiveUser.register('prof_b_$runId');
    addTearDown(other.client.dispose);
    final mine = SupabaseProfileRepository(me.client);
    final others = SupabaseProfileRepository(other.client);

    await mine.setAvatar('arcade');
    expect((await mine.fetch(null))!.relation, ProfileRelation.self);

    final seen = (await others.fetch(me.id))!;
    expect(seen.profile.nickname, 'prof_a_$runId');
    expect(seen.profile.avatarKey, 'arcade');
    expect(seen.relation, ProfileRelation.none);
    expect(seen.stats!.settled, 0);

    await mine.setPrivate(isPrivate: true);
    final hidden = (await others.fetch(me.id))!;
    expect(hidden.isPrivate, isTrue);
    expect(hidden.stats, isNull);
    expect((await mine.fetch(null))!.stats, isNotNull);

    await me.client.rpc<dynamic>('grant_signup_bonus_if_eligible');
    expect(await UserEventsRepository(me.client).countUnread(), 1);
    expect(await UserEventsRepository(other.client).countUnread(), 0);
  });
}
