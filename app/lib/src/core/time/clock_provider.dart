import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Current time, renewed often enough to close matches and to count down while
/// a screen is open.
final clockProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(seconds: 10), (_) => DateTime.now());
});
