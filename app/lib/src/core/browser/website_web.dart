import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// The release the server gives out now, or null if it does not tell. Written
/// into the file by scripts/build_web.sh.
Future<String?> fetchServedRelease() async {
  final response = await web.window
      .fetch('version.json'.toJS, web.RequestInit(cache: 'no-store'))
      .toDart;
  if (!response.ok) return null;
  final json = jsonDecode((await response.text().toDart).toDart);
  return (json as Map<String, dynamic>)['release'] as String?;
}

void reloadPage() => web.window.location.reload();
