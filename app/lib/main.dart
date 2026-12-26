import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/app/app.dart';
import 'src/core/clients/supabase_provider.dart';
import 'src/core/errors/error_reporting.dart';
import 'src/core/settings/display_settings.dart';

const _supabaseUrlDefine = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKeyDefine = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  // Browser only. Plain addresses, because the links in the emails need them.
  // Those links can bring an error after the #, so that part is kept.
  setUrlStrategy(PathUrlStrategy(BrowserPlatformLocation(), true));
  // Reloading the page then keeps a screen that was opened from another one.
  GoRouter.optionURLReflectsImperativeAPIs = true;
  WidgetsFlutterBinding.ensureInitialized();
  PlatformDispatcher.instance.onError = _handleUncaughtError;
  // Keeps the handler above and calls it after reporting.
  await startErrorReporting();
  await _bootstrapApp();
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
      observers: const [ErrorReportingObserver()],
      overrides: [
        supabaseConfigProvider.overrideWithValue(supabaseConfig),
        initialDisplaySettingsProvider.overrideWithValue(displaySettings),
      ],
      child: const TipsterinoApp(),
    ),
  );
}

/// Returns whether the error is dealt with.
bool _handleUncaughtError(Object error, StackTrace stack) {
  if (!isExpiredLinkError(error)) return false;
  debugPrint('Handled deep link AuthException: $error');
  return true;
}
