import 'package:flutter/material.dart';

import 'package:tipsterino/src/features/gifts/gifts.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';

/// The badge with a title and lines next to it.
class MembershipHero extends StatelessWidget {
  const MembershipHero({
    super.key,
    this.months = 1,
    required this.title,
    required this.lines,
  });

  final int months;
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => HeroBox(
    child: Row(
      spacing: 16,
      children: [
        ExcludeSemantics(child: ClubBadge(months, height: 88)),
        Expanded(
          child: Builder(
            // The colors of the text are those inside the box.
            builder: (context) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                for (final line in lines) Text(line),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
