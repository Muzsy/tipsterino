import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/surprises/surprises.dart';

import 'machine_scene.dart';

/// The machine answers when it is poked, and in the end it juggles a ball. The
/// first time it tells a secret, then for a while that there are no more, and
/// later now and then something kind.
class TalkingMachineScene extends ConsumerStatefulWidget {
  const TalkingMachineScene({super.key, required this.line, this.player});

  /// What it says otherwise.
  final String line;
  final Widget? player;

  @override
  ConsumerState<TalkingMachineScene> createState() =>
      _TalkingMachineSceneState();
}

class _TalkingMachineSceneState extends ConsumerState<TalkingMachineScene> {
  /// Until this time it only says that there are no more secrets.
  static const _timesWithoutKindness = 4;
  static final _random = Random();

  String? _answer;

  /// Its last answer to all the pokes, which it does not say twice in a row.
  String? _last;
  bool _juggles = false;
  Timer? _silence;

  Future<void> _poke(int count) async {
    if (_juggles) return;
    final loc = AppLocalizations.of(context)!;
    if (count < Pokeable.pokes) {
      _say(loc.robotPoked[count - 1], const Duration(seconds: 4));
      return;
    }
    final found = await findSurprise(ref, Surprise.robot);
    if (!mounted) return;
    final isKind = found > _timesWithoutKindness && _random.nextInt(5) < 2;
    final lines = [
      for (final line in isKind ? loc.robotKind : loc.robotAgain)
        if (line != _last) line,
    ];
    _last = switch (found) {
      1 => loc.robotSecret,
      2 => loc.robotAgain.first,
      _ => lines[_random.nextInt(lines.length)],
    };
    _say(_last!, const Duration(seconds: 7), juggles: true);
  }

  void _say(String answer, Duration time, {bool juggles = false}) {
    _silence?.cancel();
    _silence = Timer(
      time,
      () => setState(() {
        _answer = null;
        _juggles = false;
      }),
    );
    setState(() {
      _answer = answer;
      _juggles = juggles;
    });
  }

  @override
  void dispose() {
    _silence?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MachineScene(
    line: _answer ?? widget.line,
    isAnswer: _answer != null,
    juggles: _juggles,
    onPoke: ref.watch(surprisesEnabledProvider) ? _poke : null,
    player: widget.player,
  );
}
