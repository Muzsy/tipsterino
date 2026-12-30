import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/guide_step.dart';

/// Where the things are that the guide points at.
final guideTargetsProvider = Provider<GuideTargets>((_) => GuideTargets());

class GuideTargets {
  final _contexts = <GuideSpot, List<BuildContext>>{};

  /// The latest one, as the screen before may still be there during a change.
  /// Pages of the menu stay alive out of sight, with their tickers off.
  BuildContext? operator [](GuideSpot spot) => _contexts[spot]
      ?.where((it) => TickerMode.getValuesNotifier(it).value.enabled)
      .lastOrNull;

  void _add(GuideSpot spot, BuildContext context) =>
      _contexts.putIfAbsent(spot, () => []).add(context);

  void _remove(GuideSpot spot, BuildContext context) =>
      _contexts[spot]?.remove(context);
}

/// Marks [child] as something the guide can point at.
class GuideTarget extends ConsumerStatefulWidget {
  const GuideTarget({super.key, required this.spot, required this.child});

  final GuideSpot spot;
  final Widget child;

  @override
  ConsumerState<GuideTarget> createState() => _GuideTargetState();
}

class _GuideTargetState extends ConsumerState<GuideTarget> {
  late final GuideTargets _targets = ref.read(guideTargetsProvider);

  @override
  void initState() {
    super.initState();
    _targets._add(widget.spot, context);
  }

  @override
  void dispose() {
    _targets._remove(widget.spot, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
