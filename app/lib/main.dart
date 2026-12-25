import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/app/app.dart';
import 'src/core/clients/supabase_provider.dart';
import 'src/core/settings/display_settings.dart';

const _supabaseUrlDefine = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKeyDefine = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _setupGlobalErrorHandling();

  runZonedGuarded<void>(
    () {
      _bootstrapApp();
    },
    (error, stack) {
      _handleGlobalError(error, stack);
    },
  );
}

Future<void> _bootstrapApp() async {
  final supabaseUrl = _supabaseUrlDefine.isNotEmpty ? _supabaseUrlDefine : null;
  final supabaseAnonKey = _supabaseAnonKeyDefine.isNotEmpty
      ? _supabaseAnonKeyDefine
      : null;

  final hasSupabaseConfig =
      (supabaseUrl?.isNotEmpty ?? false) &&
      (supabaseAnonKey?.isNotEmpty ?? false);

  bool isSupabaseReady = false;
  SupabaseClient? client;

  if (hasSupabaseConfig) {
    try {
      await Supabase.initialize(
        url: supabaseUrl!,
        anonKey: supabaseAnonKey!,
        debug: false,
        authOptions: const FlutterAuthClientOptions(detectSessionInUri: false),
      );
      client = Supabase.instance.client;
      isSupabaseReady = true;
    } catch (error) {
      debugPrint('Supabase initialization failed: $error');
    }
  }

  final supabaseConfig = isSupabaseReady
      ? SupabaseConfiguration(isConfigured: true, client: client)
      : const SupabaseConfiguration(isConfigured: false);

  DisplaySettings displaySettings = const DisplaySettings();
  try {
    displaySettings = await DisplaySettings.load();
  } catch (error) {
    debugPrint('Loading the display settings failed: $error');
  }

  runApp(
    ProviderScope(
      overrides: [
        supabaseConfigProvider.overrideWithValue(supabaseConfig),
        initialDisplaySettingsProvider.overrideWithValue(displaySettings),
      ],
      child: const TipsterinoApp(),
    ),
  );
}

void _setupGlobalErrorHandling() {
  PlatformDispatcher.instance.onError = (error, stack) {
    if (_isDeepLinkAuthException(error)) {
      debugPrint('Handled deep link AuthException: $error');
      return true;
    }
    return false;
  };
}

void _handleGlobalError(Object error, StackTrace stack) {
  if (_isDeepLinkAuthException(error)) {
    debugPrint('Handled deep link AuthException in zone: $error');
    return;
  }
  Zone.root.handleUncaughtError(error, stack);
}

bool _isDeepLinkAuthException(Object error) {
  if (error is AuthException) {
    final message = error.message.toLowerCase();
    final code = error.code?.toLowerCase();
    final statusCode = error.statusCode;

    return message.contains('expired') ||
        message.contains('invalid') ||
        message.contains('access_denied') ||
        code == 'access_denied' ||
        statusCode == '403';
  }
  return false;
}
