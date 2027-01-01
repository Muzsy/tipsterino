import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/football_quiz/data/football_quiz_repository.dart';
import 'package:tipsterino/src/features/football_quiz/presentation/football_quiz_providers.dart';

class FootballQuizImportTab extends ConsumerStatefulWidget {
  const FootballQuizImportTab({super.key});

  @override
  ConsumerState<FootballQuizImportTab> createState() =>
      _FootballQuizImportTabState();
}

class _FootballQuizImportTabState extends ConsumerState<FootballQuizImportTab> {
  final _input = TextEditingController();
  bool _busy = false;
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final loc = AppLocalizations.of(context)!;
    final repository = ref.read(footballQuizRepositoryProvider);
    setState(() {
      _busy = true;
      _message = null;
    });
    String message;
    var isError = true;
    try {
      final batch = jsonDecode(_input.text);
      if (batch is! List || batch.isEmpty || batch.length > 250) {
        throw const FormatException();
      }
      final count = await repository!.importQuestions(batch);
      message = loc.football_quiz_import_done(count);
      isError = false;
    } on FormatException {
      message = loc.football_quiz_import_invalid;
    } on FootballQuizImportException catch (error) {
      final row = error.row;
      message = row == null
          ? loc.football_quiz_import_invalid
          : loc.football_quiz_import_row(row);
    } catch (_) {
      message = loc.football_quiz_import_failed;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = message;
      _isError = isError;
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final message = _message;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(loc.football_quiz_import_hint),
        const SizedBox(height: 12),
        TextField(
          controller: _input,
          enabled: !_busy,
          minLines: 5,
          maxLines: 14,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: loc.football_quiz_import_json,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy ? null : _submit,
          icon: const Icon(Icons.upload_file),
          label: Text(loc.football_quiz_import_submit),
        ),
        if (_busy) const LinearProgressIndicator(),
        if (message != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: TextStyle(
                  color: _isError ? Theme.of(context).colorScheme.error : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
