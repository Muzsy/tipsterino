import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/scene.dart';

import '../../domain/membership.dart';
import '../membership_labels.dart';

/// A price as a season ticket. Both are equally big, whichever is chosen.
class PricePass extends StatelessWidget {
  const PricePass(
    this.price, {
    super.key,
    required this.isSelected,
    required this.onTap,
  });

  final MembershipPrice price;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final skin = AppSkin.of(context);
    final palette = skin.palette;
    final isYear = price.interval == BillingInterval.year;
    final colors = isYear ? skin.style.cupScene : skin.style.friendScene;
    // Rounded up, so that it never looks cheaper than it is.
    final perMonth = price.currency == 'HUF'
        ? (price.amount / 12).ceil()
        : (price.amount * 100 / 12).ceil() / 100;
    return Semantics(
      selected: isSelected,
      button: true,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: isSelected ? palette.tint : null,
        shape: RoundedRectangleBorder(
          borderRadius: skin.cardRadius,
          side: isSelected
              ? BorderSide(color: palette.primary, width: 4)
              : BorderSide(color: palette.cardBorder, width: 2),
        ),
        child: InkWell(
          onTap: onTap,
          child: Column(
            children: [
              SceneGround(
                colors: colors,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 60),
                  padding: const EdgeInsets.all(8),
                  alignment: Alignment.center,
                  child: Text(
                    loc.membership_interval(price.interval.name),
                    style: textTheme.titleMedium?.copyWith(color: colors.text),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              CustomPaint(
                size: const Size(double.infinity, 3),
                painter: _TearLine(palette.muted),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  spacing: 4,
                  children: [
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                    ),
                    FittedBox(
                      child: Text(
                        loc.money(price.amount, price.currency),
                        style: textTheme.headlineSmall,
                      ),
                    ),
                    Text(loc.membership_paid(price.interval.name)),
                    if (isYear)
                      Text(
                        loc.membership_per_month(
                          loc.money(perMonth, price.currency),
                        ),
                        style: textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Where a ticket is torn.
class _TearLine extends CustomPainter {
  const _TearLine(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (var x = 12.0; x < size.width - 12; x += 10) {
      canvas.drawLine(Offset(x, 1), Offset(x + 5, 1), paint);
    }
  }

  @override
  bool shouldRepaint(_TearLine old) => old.color != color;
}
