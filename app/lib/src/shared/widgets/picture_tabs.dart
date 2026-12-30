import 'package:flutter/material.dart';

import '../theme/app_skin.dart';

/// Tabs with a picture and a name below it.
class PictureTabs<T extends Enum> extends StatelessWidget {
  const PictureTabs({
    super.key,
    required this.label,
    required this.tabs,
    required this.current,
    required this.onOpen,
  });

  /// Of all of them, for a screen reader.
  final String label;

  /// Each tab has the key `tab_` and the name of its value.
  final List<({T value, String name, Widget picture})> tabs;
  final T current;
  final ValueChanged<T> onOpen;

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    return Semantics(
      container: true,
      label: label,
      child: Material(
        color: palette.card,
        child: Row(
          children: [
            for (final (:value, :name, :picture) in tabs)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: value == current,
                  label: name,
                  excludeSemantics: true,
                  onTap: () => onOpen(value),
                  child: InkWell(
                    key: ValueKey('tab_${value.name}'),
                    onTap: () => onOpen(value),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(2, 8, 2, 4),
                      decoration: BoxDecoration(
                        color: value == current ? palette.tint : null,
                        border: Border(
                          bottom: BorderSide(
                            color: value == current
                                ? palette.primary
                                : palette.cardBorder,
                            width: 4,
                          ),
                        ),
                      ),
                      child: Column(
                        spacing: 4,
                        children: [
                          SizedBox(height: 36, child: Center(child: picture)),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: palette.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
