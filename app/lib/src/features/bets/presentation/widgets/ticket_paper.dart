import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/result_colors.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';
import 'package:tipsterino/src/shared/widgets/scene.dart';

import '../../domain/ticket.dart';
import '../bet_labels.dart';

/// A ticket made of paper: a coloured top with the stamp of its status, and one
/// part below another with a line to tear along between them.
class TicketPaper extends StatelessWidget {
  const TicketPaper({
    super.key,
    required this.ticket,
    required this.header,
    required this.parts,
    this.onTap,
    this.cover,
  });

  final Ticket ticket;

  /// Below the number of tips and the stamp.
  final Widget header;
  final List<Widget> parts;
  final VoidCallback? onTap;

  /// Above everything, without taking taps.
  final Widget? cover;

  @override
  Widget build(BuildContext context) {
    final colors = ticketColors(context, ticket.status);
    final textTheme = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SceneGround(
                  colors: colors,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: [
                        Row(
                          spacing: 8,
                          children: [
                            Expanded(
                              child: Text(
                                AppLocalizations.of(
                                  context,
                                )!.ticket_tips_count(ticket.tips.length),
                                style: textTheme.titleLarge?.copyWith(
                                  color: colors.text,
                                ),
                              ),
                            ),
                            _Stamp(ticket.status, colors: colors),
                          ],
                        ),
                        header,
                      ],
                    ),
                  ),
                ),
                for (final part in parts) ...[
                  const _TearLine(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    child: part,
                  ),
                ],
              ],
            ),
          ),
          if (cover case final cover?) Positioned.fill(child: cover),
        ],
      ),
    );
  }
}

/// Of the top of a ticket. The stamp says the same in words.
SceneColors ticketColors(BuildContext context, TicketStatus status) =>
    switch (status) {
      TicketStatus.open => AppSkin.of(context).style.friendScene,
      TicketStatus.won => (ground: ResultColors.won, text: ResultColors.text),
      _ => (ground: ResultColors.draw, text: ResultColors.text),
    };

class _Stamp extends StatelessWidget {
  const _Stamp(this.status, {required this.colors});

  final TicketStatus status;
  final SceneColors colors;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: status == TicketStatus.won ? -0.07 : 0,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.ground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.text, width: 2.5),
      ),
      child: Text(
        AppLocalizations.of(context)!.ticketStatus(status),
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(color: colors.text),
      ),
    ),
  );
}

/// A dashed line with a hole at both edges, without a height of its own.
class _TearLine extends StatelessWidget {
  const _TearLine();

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    return CustomPaint(
      size: const Size(double.infinity, 0),
      painter: _TearLinePainter(
        hole: Theme.of(context).scaffoldBackgroundColor,
        line: skin.palette.cardBorder,
        width: skin.style.outlineWidth.clamp(1.5, 3),
      ),
    );
  }
}

class _TearLinePainter extends CustomPainter {
  const _TearLinePainter({
    required this.hole,
    required this.line,
    required this.width,
  });

  final Color hole;
  final Color line;
  final double width;

  static const _radius = 11.0;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    for (var x = _radius + 6; x < size.width - _radius - 6; x += 10) {
      canvas.drawLine(Offset(x, 0), Offset(x + 6, 0), stroke);
    }
    for (final x in [0.0, size.width]) {
      canvas
        ..drawCircle(Offset(x, 0), _radius, Paint()..color = hole)
        ..drawCircle(Offset(x, 0), _radius, stroke);
    }
  }

  @override
  bool shouldRepaint(_TearLinePainter old) =>
      old.hole != hole || old.line != line || old.width != width;
}

/// Whether a tip came in, as a picture. The word has to be beside it, or in
/// [semanticsLabel].
class TipMark extends StatelessWidget {
  const TipMark(this.status, {super.key, this.size = 20, this.semanticsLabel});

  final TipStatus status;
  final double size;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (status) {
      TipStatus.won => (ResultColors.won, Icons.check),
      TipStatus.lost => (ResultColors.lost, Icons.close),
      TipStatus.open => (ResultColors.draw, Icons.schedule),
      _ => (ResultColors.draw, Icons.remove),
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: SceneInk.white, width: 1.5),
      ),
      child: Icon(
        icon,
        size: size * 0.7,
        color: ResultColors.text,
        semanticLabel: semanticsLabel,
      ),
    );
  }
}

/// The teams of every tip with its mark. Of a long ticket only the first ones.
class TicketTeams extends StatelessWidget {
  const TicketTeams(this.ticket, {super.key});

  final Ticket ticket;

  static const _max = 6;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final more = ticket.tips.length - _max;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final tip in ticket.tips.take(_max))
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: SceneInk.white,
                  borderRadius: skin.controlRadius,
                ),
                child: TeamPairPicture(
                  homeTeam: tip.homeTeam,
                  awayTeam: tip.awayTeam,
                ),
              ),
              Positioned(
                right: -8,
                top: -8,
                child: TipMark(
                  tip.status,
                  size: 22,
                  semanticsLabel:
                      '${tip.homeTeam} – ${tip.awayTeam}: '
                      '${loc.tipStatus(tip.status)}',
                ),
              ),
            ],
          ),
        if (more > 0)
          Text(
            '+${loc.number(more)}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: ticketColors(context, ticket.status).text,
            ),
          ),
      ],
    );
  }
}

/// Lines like the ones a shop reads, different on every ticket. Only a
/// decoration.
class TicketBarcode extends StatelessWidget {
  const TicketBarcode(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(120, 32),
    painter: _BarcodePainter(id, Theme.of(context).colorScheme.onSurface),
  );
}

class _BarcodePainter extends CustomPainter {
  const _BarcodePainter(this.id, this.color);

  final String id;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (id.isEmpty) return;
    final paint = Paint()..color = color;
    var x = 0.0;
    for (var i = 0; ; i++) {
      final unit = id.codeUnitAt(i % id.length) + i;
      final bar = 1.0 + unit % 4;
      if (x + bar > size.width) return;
      canvas.drawRect(Rect.fromLTWH(x, 0, bar, size.height), paint);
      x += bar + 1.5 + unit ~/ 4 % 3;
    }
  }

  @override
  bool shouldRepaint(_BarcodePainter old) => old.id != id || old.color != color;
}
