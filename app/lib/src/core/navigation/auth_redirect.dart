import 'package:flutter/foundation.dart';

/// Address in an email that brings the user back to [path]: the app on a phone,
/// this website in a browser.
///
/// Each one must be on the redirect list of the Supabase server, otherwise the
/// link opens the front page. The app's address must also match the intent
/// filter in AndroidManifest.xml.
String authRedirectUri(String path, {bool isWeb = kIsWeb, Uri? base}) => isWeb
    ? (base ?? Uri.base).resolve(path).toString()
    : 'io.tipsterino://auth-callback$path';
