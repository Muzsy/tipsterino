import 'dart:async';

/// Collects what the widgets of a screen ask for one by one, and asks the server
/// for all of it in one call.
class BatchLoader<T> {
  BatchLoader(this._fetch, {required this.maxIds});

  /// Those ids are missing from the answer that have nothing.
  final Future<Map<String, T>> Function(List<String> ids) _fetch;

  /// The most ids in one call.
  final int maxIds;
  final _waiting = <String, Completer<T?>>{};

  Future<T?> load(String id) {
    if (_waiting.isEmpty) scheduleMicrotask(_send);
    return (_waiting[id] ??= Completer()).future;
  }

  Future<void> _send() async {
    final waiting = Map.of(_waiting);
    _waiting.clear();
    final ids = [...waiting.keys];
    for (var start = 0; start < ids.length; start += maxIds) {
      final part = ids.skip(start).take(maxIds).toList();
      try {
        final found = await _fetch(part);
        for (final id in part) {
          waiting[id]!.complete(found[id]);
        }
      } catch (error, stack) {
        for (final id in part) {
          waiting[id]!.completeError(error, stack);
        }
      }
    }
  }
}
