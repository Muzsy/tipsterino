import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/guide_step.dart';
import '../state/guide_providers.dart';
import 'guide_card.dart';
import 'guide_target.dart';

/// Shows the guide above the whole app: opens the screen of each step, darkens
/// it, and leaves what the step is about bright. Nothing below can be used
/// meanwhile.
class GuideHost extends ConsumerStatefulWidget {
  const GuideHost({super.key, required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<GuideHost> createState() => _GuideHostState();
}

class _GuideHostState extends ConsumerState<GuideHost> {
  final _cardKey = GlobalKey();

  /// The bright places of the current step.
  List<Rect> _spots = const [];

  /// Whether the first place was already scrolled to in this step.
  bool _hasScrolled = false;
  bool _isMeasuring = false;

  void _onStep(GuideStep? step) {
    _hasScrolled = false;
    _spots = const [];
    if (step == null) return;
    if (widget.router.state.uri.path != step.path) widget.router.go(step.path);
    _measureAfterFrame();
  }

  /// Runs after every frame while the guide is open, because the screen below
  /// loads and moves. It does not ask for frames itself.
  void _measureAfterFrame() {
    if (_isMeasuring) return;
    _isMeasuring = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isMeasuring = false;
      if (!mounted) return;
      final step = ref.read(guideProvider);
      if (step == null) return;
      _measure(step);
      _measureAfterFrame();
    });
  }

  void _measure(GuideStep step) {
    final targets = ref.read(guideTargetsProvider);
    final own = context.findRenderObject()! as RenderBox;
    final spots = <Rect>[];
    for (final (index, spot) in step.spots.indexed) {
      final target = targets[spot];
      if (target == null || !target.mounted) continue;
      final box = target.findRenderObject();
      if (box is! RenderBox || !box.hasSize || box.size.isEmpty) continue;
      final rect = box.localToGlobal(Offset.zero, ancestor: own) & box.size;
      spots.add(rect);
      if (index == 0 && !_hasScrolled) {
        _hasScrolled = true;
        _scrollTo(target, rect, own);
      }
    }
    if (!listEquals(spots, _spots)) setState(() => _spots = spots);
  }

  /// Only if the card would cover it.
  void _scrollTo(BuildContext target, Rect rect, RenderBox own) {
    final card = _cardKey.currentContext?.findRenderObject();
    if (card is! RenderBox || !card.hasSize) return;
    final cardTop = card.localToGlobal(Offset.zero, ancestor: own).dy;
    if (rect.top >= 0 && rect.bottom <= cardTop) return;
    if (Scrollable.maybeOf(target) == null) return;
    Scrollable.ensureVisible(
      target,
      alignment: 0.04,
      duration: const Duration(milliseconds: 250),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(guideProvider, (_, step) => _onStep(step));
    final step = ref.watch(guideProvider);
    final isOpen = step != null;
    return Stack(
      children: [
        ExcludeFocus(
          excluding: isOpen,
          child: ExcludeSemantics(excluding: isOpen, child: widget.child),
        ),
        if (step != null) ...[
          Positioned.fill(
            child: AbsorbPointer(
              child: CustomPaint(
                painter: _DarkPainter(
                  spots: _spots,
                  radius: AppSkin.of(context).cardRadius.topLeft,
                  dark: Theme.of(
                    context,
                  ).colorScheme.scrim.withValues(alpha: 0.62),
                  line: AppSkin.of(context).palette.navSelected,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape): ref
                    .read(guideProvider.notifier)
                    .close,
              },
              child: Focus(
                autofocus: true,
                child: GuideCard(
                  key: ValueKey(step),
                  cardKey: _cardKey,
                  step: step,
                  onOpen: (path) => widget.router.push(path),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DarkPainter extends CustomPainter {
  const _DarkPainter({
    required this.spots,
    required this.radius,
    required this.dark,
    required this.line,
  });

  final List<Rect> spots;
  final Radius radius;
  final Color dark;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final holes = [
      for (final spot in spots)
        RRect.fromRectAndRadius(spot.inflate(4), radius),
    ];
    // One path, because the web build fills the holes of Path.combine too.
    final area = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    holes.forEach(area.addRRect);
    canvas.drawPath(area, Paint()..color = dark);
    final border = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (final hole in holes) {
      canvas.drawRRect(hole, border);
    }
  }

  @override
  bool shouldRepaint(_DarkPainter old) =>
      !listEquals(old.spots, spots) ||
      old.radius != radius ||
      old.dark != dark ||
      old.line != line;
}
