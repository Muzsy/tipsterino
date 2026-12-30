import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/core/clients/live_query.dart';

/// Answers like the Realtime server, as far as the client needs it.
class _FakeRealtime {
  late final HttpServer _http;
  final _sockets = <WebSocket>[];

  /// The topics that were joined, in order.
  final joined = <String>[];

  /// Whether a new subscription is refused.
  bool refuses = false;

  Future<SupabaseClient> start() async {
    _http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _http.listen((request) async {
      final socket = await WebSocketTransformer.upgrade(request);
      _sockets.add(socket);
      socket.listen((text) {
        final message = jsonDecode(text as String) as Map<String, dynamic>;
        if (message['event'] != 'phx_join') return;
        final topic = message['topic'] as String;
        joined.add(topic);
        final changes =
            ((message['payload'] as Map)['config'] as Map)['postgres_changes']
                as List;
        _send(topic, 'phx_reply', {
          'status': refuses ? 'error' : 'ok',
          'response': refuses
              ? {'reason': 'Token has expired'}
              : {
                  'postgres_changes': [
                    for (final (index, change) in changes.indexed)
                      {...change as Map<String, dynamic>, 'id': index},
                  ],
                },
        }, ref: message['ref'] as String);
      });
    });
    return SupabaseClient('http://127.0.0.1:${_http.port}', 'key');
  }

  void _send(String topic, String event, Object payload, {String? ref}) {
    for (final socket in _sockets) {
      socket.add(
        jsonEncode({
          'topic': topic,
          'event': event,
          'payload': payload,
          'ref': ref,
        }),
      );
    }
  }

  /// Ends the last subscription, as the server does with an expired token.
  void close() => _send(joined.last, 'phx_close', const <String, dynamic>{});

  Future<void> stop() => _http.close(force: true);
}

void main() {
  late _FakeRealtime server;
  late SupabaseClient client;
  late int fetches;
  StreamSubscription<int>? subscription;

  setUp(() async {
    server = _FakeRealtime();
    client = await server.start();
    fetches = 0;
  });

  tearDown(() async {
    // The fake does not answer that the user left.
    unawaited(subscription?.cancel());
    await client.dispose();
    await server.stop();
  });

  void watch({Duration? refreshEvery}) => subscription = watchUserRows(
    client,
    table: 'team_messages',
    userColumns: const ['team_id'],
    userId: 'team',
    fetch: () async => ++fetches,
    refreshEvery: refreshEvery,
    checkEvery: const Duration(milliseconds: 200),
  ).listen((_) {});

  Future<void> until(bool Function() isDone) async {
    for (var i = 0; i < 100 && !isDone(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(isDone(), isTrue);
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 500));

  test('a working subscription is left alone', () async {
    watch();
    await until(() => server.joined.length == 1);
    await settle();
    final before = fetches;
    await settle();
    expect(server.joined, hasLength(1));
    expect(fetches, before);
  });

  test('subscribes again when the server ends the subscription', () async {
    watch();
    await until(() => server.joined.length == 1);
    await settle();
    final before = fetches;
    server.close();
    await until(() => server.joined.length == 2);
    // What happened in between is loaded.
    await until(() => fetches > before);
    await settle();
    expect(server.joined, hasLength(2));
  });

  test('keeps loading and trying while it is refused', () async {
    server.refuses = true;
    watch();
    await until(() => server.joined.length >= 2 && fetches >= 3);
    server.refuses = false;
    final before = server.joined.length;
    await until(() => server.joined.length > before);
    await settle();
    final joins = server.joined.length;
    await settle();
    expect(server.joined, hasLength(joins));
  });

  test('an open chat is also loaded without a signal', () async {
    watch(refreshEvery: const Duration(milliseconds: 100));
    await until(() => server.joined.length == 1);
    await until(() => fetches >= 5);
    expect(server.joined, hasLength(1));
  });
}
