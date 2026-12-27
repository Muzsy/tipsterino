import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/features/auth/presentation/state/verify_email_pending_provider.dart';

void main() {
  group('VerifyEmailPendingState.copyWith', () {
    test('keeps error when omitted', () {
      const initial = VerifyEmailPendingState(error: 'previous error');

      final next = initial.copyWith(isSending: true);

      expect(next.error, 'previous error');
      expect(next.isSending, isTrue);
    });

    test('allows explicit error reset to null', () {
      const initial = VerifyEmailPendingState(error: 'previous error');

      final next = initial.copyWith(error: null);

      expect(next.error, isNull);
    });

    test('updates error when a new message is provided', () {
      const initial = VerifyEmailPendingState(error: 'previous error');

      final next = initial.copyWith(error: 'new error');

      expect(next.error, 'new error');
    });
  });
}
