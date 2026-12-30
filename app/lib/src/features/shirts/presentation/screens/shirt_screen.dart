import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/membership/membership.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/shirt.dart';
import '../shirt_colors.dart';
import '../state/shirts_providers.dart';
import '../widgets/shirt_picture.dart';

/// The user designs the own shirt here, or deletes it.
class ShirtScreen extends ConsumerStatefulWidget {
  const ShirtScreen({super.key});

  @override
  ConsumerState<ShirtScreen> createState() => _ShirtScreenState();
}

class _ShirtScreenState extends ConsumerState<ShirtScreen> {
  /// Null until something is changed.
  Shirt? _changed;
  ShirtPart _part = ShirtPart.main;
  bool _isSaving = false;

  Future<void> _run(
    Future<bool> Function() action,
    String done,
    String refused,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    // The user may have left the screen by the time it is done.
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => _isSaving = true);
    String message;
    var isDone = false;
    try {
      isDone = await action();
      message = isDone ? done : refused;
      container
        ..invalidate(shirtLoaderProvider)
        ..invalidate(myShirtProvider);
    } catch (error) {
      debugPrint('Saving the shirt failed: $error');
      message = loc.settings_save_error;
    }
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (!isDone) return;
    context.canPop() ? context.pop() : context.go('/profile');
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(myShirtProvider);
    final mine = state.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(loc.shirt_title)),
      body: mine != null
          ? _designer(loc, mine)
          : state.hasError && !state.isLoading
          ? MessageView.error(
              text: loc.shirt_load_error,
              onRetry: () => ref.invalidate(myShirtProvider),
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _designer(AppLocalizations loc, MyShirt mine) {
    final shirt = _changed ?? mine.shirt ?? Shirt.initial;
    final name =
        ref.watch(profileProvider(null)).valueOrNull?.profile.nickname ?? '';
    final repository = ref.watch(shirtsRepositoryProvider);
    final isIdle = !_isSaving && repository != null;
    return Column(
      children: [
        // Always in sight, so every change shows.
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: HeroBox(
            child: Center(child: ShirtPicture(shirt, name: name, width: 150)),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              if (mine.canDesign) ...[
                ..._controls(loc, shirt),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: isIdle && shirt != mine.shirt
                      ? () => _run(
                          () => repository.save(shirt),
                          loc.shirt_saved,
                          loc.shirt_not_allowed,
                        )
                      : null,
                  child: Text(loc.shirt_save),
                ),
              ] else ...[
                Text(loc.shirt_not_allowed),
                const MembershipButton(),
              ],
              if (mine.shirt != null)
                TextButton(
                  onPressed: isIdle
                      ? () => _run(
                          () async {
                            await repository.remove();
                            // A ready shirt stays on.
                            if (mine.worn case final worn?
                                when worn != ownShirtCode) {
                              await repository.wear(worn);
                            }
                            return true;
                          },
                          loc.shirt_deleted,
                          loc.settings_save_error,
                        )
                      : null,
                  child: Text(loc.shirt_delete),
                ),
              const SizedBox(height: 8),
              Text(
                loc.shirt_where,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _controls(AppLocalizations loc, Shirt shirt) => [
    SectionTitle(loc.shirt_pattern),
    LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 4 * 8) / 5;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final pattern in ShirtPattern.designable)
              SizedBox(
                // Not wider on a computer than what is needed.
                width: width.clamp(0, 88),
                child: _Choice(
                  label: loc.shirt_pattern_name(pattern.name),
                  isSelected: shirt.pattern == pattern,
                  onTap: () => setState(
                    () => _changed = shirt.copyWith(pattern: pattern),
                  ),
                  child: Center(
                    child: ShirtPicture(
                      shirt.copyWith(pattern: pattern),
                      width: 40,
                      isBlank: true,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
    SectionTitle(loc.shirt_colors),
    Wrap(
      spacing: 8,
      children: [
        for (final part in ShirtPart.values)
          // A plain shirt has nothing to paint with the second colour.
          if (part != ShirtPart.pattern || shirt.pattern != ShirtPattern.plain)
            ChoiceChip(
              label: Text(loc.shirt_part(part.name)),
              selected: _shownPart(shirt) == part,
              onSelected: (_) => setState(() => _part = part),
            ),
      ],
    ),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final color in ShirtColor.values)
          _ColorButton(
            color: color,
            label: loc.shirt_color(color.name),
            isSelected: shirt.colorOf(_shownPart(shirt)) == color,
            onTap: () => setState(
              () => _changed = shirt.paint(_shownPart(shirt), color),
            ),
          ),
      ],
    ),
    SectionTitle(loc.shirt_number(shirt.number)),
    Row(
      children: [
        IconButton(
          tooltip: loc.shirt_number_less,
          onPressed: shirt.number > 1
              ? () => _setNumber(shirt, shirt.number - 1)
              : null,
          icon: const Icon(Icons.remove),
        ),
        Expanded(
          child: Slider(
            min: 1,
            max: Shirt.maxNumber.toDouble(),
            divisions: Shirt.maxNumber - 1,
            value: shirt.number.toDouble(),
            semanticFormatterCallback: (value) =>
                loc.shirt_number(value.round()),
            onChanged: (value) => _setNumber(shirt, value.round()),
          ),
        ),
        IconButton(
          tooltip: loc.shirt_number_more,
          onPressed: shirt.number < Shirt.maxNumber
              ? () => _setNumber(shirt, shirt.number + 1)
              : null,
          icon: const Icon(Icons.add),
        ),
      ],
    ),
  ];

  ShirtPart _shownPart(Shirt shirt) =>
      _part == ShirtPart.pattern && shirt.pattern == ShirtPattern.plain
      ? ShirtPart.main
      : _part;

  void _setNumber(Shirt shirt, int number) =>
      setState(() => _changed = shirt.copyWith(number: number));
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: InkWell(
          borderRadius: skin.controlRadius,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? skin.palette.tint : skin.palette.card,
              borderRadius: skin.controlRadius,
              border: Border.all(
                color: isSelected
                    ? skin.palette.primary
                    : skin.palette.cardBorder,
                width: 2,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _ColorButton extends StatelessWidget {
  const _ColorButton({
    required this.color,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final ShirtColor color;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    final value = color.value;
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: value,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? palette.primary : palette.cardBorder,
                width: isSelected ? 4 : 2,
              ),
            ),
            child: isSelected
                ? Icon(Icons.check, color: inkOn(value), size: 24)
                : null,
          ),
        ),
      ),
    );
  }
}
