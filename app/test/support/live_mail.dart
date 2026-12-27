import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

/// The mail server of the local stack, see supabase/config.toml.
const _mailUrl = String.fromEnvironment(
  'MAIL_URL',
  defaultValue: 'http://127.0.0.1:54324',
);

/// Waits for the last email sent to [address] and returns the link in it.
Future<Uri> linkInEmail(String address) async {
  for (var attempt = 0; attempt < 20; attempt++) {
    final list = await http.get(
      Uri.parse(
        '$_mailUrl/api/v1/search',
      ).replace(queryParameters: {'query': 'to:$address'}),
    );
    final messages = (jsonDecode(list.body) as Map)['messages'] as List;
    if (messages.isNotEmpty) {
      final id = (messages.first as Map)['ID'];
      final message = await http.get(Uri.parse('$_mailUrl/api/v1/message/$id'));
      final html = (jsonDecode(message.body) as Map)['HTML'] as String;
      final href = RegExp('href="([^"]+)"').firstMatch(html)!.group(1)!;
      return Uri.parse(href.replaceAll('&amp;', '&'));
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
  fail('No email in 10 s');
}
