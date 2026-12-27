import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/navigation/auth_redirect.dart';

class VerifyEmailPendingState {
  static const Object _undefined = Object();

  final bool isSending;
  final int cooldownRemainingSeconds;
  final Object? error;
  final DateTime? lastSuccess;

  const VerifyEmailPendingState({
    this.isSending = false,
    this.cooldownRemainingSeconds = 0,
    this.error,
    this.lastSuccess,
  });

  VerifyEmailPendingState copyWith({
    bool? isSending,
    int? cooldownRemainingSeconds,
    Object? error = _undefined,
    DateTime? lastSuccess,
  }) {
    return VerifyEmailPendingState(
      isSending: isSending ?? this.isSending,
      cooldownRemainingSeconds:
          cooldownRemainingSeconds ?? this.cooldownRemainingSeconds,
      error: identical(error, _undefined) ? this.error : error,
      lastSuccess: lastSuccess ?? this.lastSuccess,
    );
  }
}

typedef VerifyEmailResender = Future<void> Function({required String email});

final verifyEmailPendingCooldownProvider = Provider<int>((_) => 60);

final verifyEmailPendingResenderProvider = Provider<VerifyEmailResender>((ref) {
  final config = ref.watch(supabaseConfigProvider);
  if (!config.isConfigured || config.client == null) {
    return ({required String email}) async {
      throw StateError('Supabase is not configured');
    };
  }
  final client = config.client!;
  return ({required String email}) async {
    try {
      await client.auth.resend(
        type: OtpType.signup,
        email: email,
        emailRedirectTo: authRedirectUri('/auth/callback'),
      );
    } on AuthException catch (error) {
      // Only an address waiting for confirmation can run into this limit, so
      // reporting it would reveal that the account exists.
      if (error.code != 'over_email_send_rate_limit') rethrow;
    }
  };
});

class VerifyEmailPendingNotifier
    extends StateNotifier<VerifyEmailPendingState> {
  VerifyEmailPendingNotifier(this._ref)
    : super(const VerifyEmailPendingState());

  final Ref _ref;
  Timer? _cooldownTimer;

  Future<bool> resendEmail(String email) async {
    if (email.isEmpty ||
        state.isSending ||
        state.cooldownRemainingSeconds > 0) {
      return false;
    }

    final sender = _ref.read(verifyEmailPendingResenderProvider);
    state = state.copyWith(isSending: true, error: null);
    try {
      await sender(email: email);
      final now = DateTime.now();
      state = state.copyWith(isSending: false, lastSuccess: now, error: null);
      _startCooldown();
      return true;
    } catch (error) {
      state = state.copyWith(isSending: false, error: error);
      return false;
    }
  }

  void _startCooldown() {
    final seconds = _ref.read(verifyEmailPendingCooldownProvider);
    _cooldownTimer?.cancel();
    if (seconds <= 0) {
      state = state.copyWith(cooldownRemainingSeconds: 0);
      return;
    }
    state = state.copyWith(cooldownRemainingSeconds: seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final next = state.cooldownRemainingSeconds - 1;
      if (next <= 0) {
        state = state.copyWith(cooldownRemainingSeconds: 0);
        timer.cancel();
      } else {
        state = state.copyWith(cooldownRemainingSeconds: next);
      }
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }
}

final verifyEmailPendingProvider =
    StateNotifierProvider<VerifyEmailPendingNotifier, VerifyEmailPendingState>(
      (ref) => VerifyEmailPendingNotifier(ref),
    );
