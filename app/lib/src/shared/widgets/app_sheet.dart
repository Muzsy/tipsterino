import 'package:flutter/material.dart';

/// Opens [builder] in a sheet at the bottom, with a [title] and a close button
/// that stay in place while the content scrolls.
///
/// It is above the menu too, so a click anywhere outside closes it, also in a
/// wide window.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => SafeArea(
    top: false,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              const CloseButton(),
            ],
          ),
        ),
        Flexible(child: builder(context)),
      ],
    ),
  ),
);
