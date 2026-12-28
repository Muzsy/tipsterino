// Profiles and the privacy switch against a running Supabase stack.
// Run by .github/workflows/ci_db.yml; locally:
//   ./scripts/flutter.sh test test/integration/profile_integration_test.dart
@Tags(['live-supabase'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/features/events/data/user_events_repository.dart';
import 'package:tipsterino/src/features/matches/data/own_leagues_repository.dart';
import 'package:tipsterino/src/features/profile/data/profile_repository.dart';
import 'package:tipsterino/src/features/profile/domain/user_profile.dart';
import 'package:tipsterino/src/features/settings/data/account_display_repository.dart';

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

    // The unread events follow the new one, and nobody sees another user's.
    final events = UserEventsRepository(me.client);
    final counts = StreamIterator(
      events.watchUnread(me.id).map((unread) => unread.length).distinct(),
    );
    addTearDown(counts.cancel);
    expect(await counts.moveNext() ? counts.current : null, 0);
    // The server starts to forward changes some time after the channel is
    // joined.
    await Future<void>.delayed(const Duration(seconds: 5));
    await me.client.rpc<dynamic>('grant_signup_bonus_if_eligible');
    expect(await counts.moveNext() ? counts.current : null, 1);
    expect(
      await UserEventsRepository(other.client).watchUnread(me.id).first,
      isEmpty,
    );
    await events.markRead(
      id: (await events.fetchPage(offset: 0, limit: 1)).single.id,
    );
    expect(await counts.moveNext() ? counts.current : null, 0);
  });

  test('the look and the language are kept on the account', () async {
    final runId = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final me = await LiveUser.register('disp_$runId');
    addTearDown(me.client.dispose);
    final repository = SupabaseAccountDisplayRepository(me.client, me.id);

    expect(await repository.fetch(), (look: null, locale: null));
    await repository.save(look: 'stands');
    await repository.save(locale: 'system');
    expect(await repository.fetch(), (look: 'stands', locale: 'system'));
  });

  test('the own leagues are kept on the account', () async {
    final runId = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final me = await LiveUser.register('lig_$runId');
    addTearDown(me.client.dispose);
    final repository = SupabaseOwnLeaguesRepository(me.client, me.id);

    expect(await repository.fetch(), isNull);
    await repository.save({39, 140});
    expect(await repository.fetch(), {39, 140});
    await repository.save({});
    expect(await repository.fetch(), isEmpty);
  });
}
