import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The local stack, see supabase/config.toml.
const _databaseUrl = String.fromEnvironment(
  'IT_DATABASE_URL',
  defaultValue: 'postgresql://postgres:postgres@127.0.0.1:54322/postgres',
);

/// Does with psql what only the server can.
Future<void> runSql(String sql) async {
  final result = await Process.run('psql', [
    _databaseUrl,
    '-v',
    'ON_ERROR_STOP=1',
    '-c',
    sql,
  ]);
  expect(result.exitCode, 0, reason: '${result.stderr}');
}
