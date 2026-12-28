import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

import '../../domain/server_setting.dart';
import '../state/admin_providers.dart';
import 'staff_form_dialog.dart';

/// Switches first, then the numbers, then who changed what.
class ServerSettingsTab extends ConsumerWidget {
  const ServerSettingsTab({super.key});

  Future<void> _change(
    BuildContext context,
    WidgetRef ref,
    ServerSetting setting,
  ) async {
    final isDone = await openStaffForm(
      context,
      _SettingDialog(setting),
      doneMessage: AppLocalizations.of(context)!.admin_setting_saved,
    );
    if (!isDone || !context.mounted) return;
    ref.invalidate(serverSettingsProvider);
    ref.invalidate(settingChangesProvider);
    // The rest of the app uses it too.
    ref.invalidate(appSettingsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    return ref
        .watch(serverSettingsProvider)
        .when(
          skipLoadingOnReload: true,
          data: (settings) => ListView(
            children: [
              for (final setting in settings)
                if (setting.isSwitch)
                  // Asks first, so the switch itself never moves ahead.
                  SwitchListTile(
                    title: Text(setting.description),
                    subtitle: Text(setting.key),
                    value: setting.value == 1,
                    onChanged: (_) => _change(context, ref, setting),
                  )
                else if (setting.hasTesterMode)
                  ListTile(
                    title: Text(setting.description),
                    subtitle: Text(setting.key),
                    trailing: Text(
                      _stateLabel(loc, setting.value),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    onTap: () => _change(context, ref, setting),
                  ),
              const Divider(),
              for (final setting in settings)
                if (!setting.isSwitch && !setting.hasTesterMode)
                  ListTile(
                    title: Text(setting.description),
                    subtitle: Text(setting.key),
                    trailing: Text(
                      loc.number(setting.value),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    onTap: () => _change(context, ref, setting),
                  ),
              const Divider(),
              ExpansionTile(
                title: Text(loc.admin_setting_changes),
                children: const [_Changes()],
              ),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => MessageView(
            text: loc.unknown_error_try_again,
            actionLabel: loc.common_retry,
            onAction: () => ref.invalidate(serverSettingsProvider),
          ),
        );
  }
}

String _stateLabel(AppLocalizations loc, int value) => switch (value) {
  0 => loc.admin_setting_off,
  ServerSetting.testersOnly => loc.admin_setting_testers,
  _ => loc.admin_setting_on,
};

class _SettingDialog extends ConsumerStatefulWidget {
  const _SettingDialog(this.setting);

  final ServerSetting setting;

  @override
  ConsumerState<_SettingDialog> createState() => _SettingDialogState();
}

class _SettingDialogState extends ConsumerState<_SettingDialog> {
  late final _value = TextEditingController(text: '${widget.setting.value}');

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  /// The chosen state of a switch with a tester mode.
  late int _state = widget.setting.value;

  /// A switch is turned over, a number is typed in.
  int? get _newValue => switch (widget.setting) {
    ServerSetting(isSwitch: true, :final value) => 1 - value,
    ServerSetting(hasTesterMode: true) => _state,
    _ => int.tryParse(_value.text.trim()),
  };

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final setting = widget.setting;
    return StaffFormDialog(
      title: setting.description,
      submitLabel: switch (setting) {
        ServerSetting(isSwitch: true, value: 1) => loc.admin_setting_turn_off,
        ServerSetting(isSwitch: true) => loc.admin_setting_turn_on,
        _ => loc.admin_setting_save,
      },
      validate: () => switch (_newValue) {
        final value? when value >= setting.min && value <= setting.max => null,
        _ => loc.admin_refusal_out_of_range,
      },
      submit: () => ref
          .read(adminRepositoryProvider)!
          .changeSetting(setting.key, _newValue!),
      children: [
        Text(
          setting.hasTesterMode && _state == ServerSetting.testersOnly
              ? loc.admin_tester_info
              : loc.admin_setting_info,
        ),
        if (setting.key == 'feed_enabled') Text(loc.admin_setting_feed_info),
        if (setting.hasTesterMode)
          RadioGroup<int>(
            groupValue: _state,
            onChanged: (value) => setState(() => _state = value!),
            child: Column(
              children: [
                for (final value in const [0, ServerSetting.testersOnly, 1])
                  RadioListTile(
                    value: value,
                    title: Text(_stateLabel(loc, value)),
                    contentPadding: EdgeInsets.zero,
                  ),
              ],
            ),
          )
        else if (!setting.isSwitch)
          TextField(
            controller: _value,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: setting.key,
              helperText: loc.admin_setting_range(
                loc.number(setting.min),
                loc.number(setting.max),
              ),
            ),
          ),
      ],
    );
  }
}

class _Changes extends ConsumerWidget {
  const _Changes();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final changes = ref.watch(settingChangesProvider);
    if (changes.hasError && !changes.isLoading) {
      return ListTile(
        title: Text(loc.unknown_error_try_again),
        trailing: TextButton(
          onPressed: () => ref.invalidate(settingChangesProvider),
          child: Text(loc.common_retry),
        ),
      );
    }
    final items = changes.valueOrNull;
    if (items == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: CircularProgressIndicator(),
      );
    }
    if (items.isEmpty) {
      return ListTile(title: Text(loc.admin_setting_changes_none));
    }
    return Column(
      children: [
        for (final change in items)
          ListTile(
            title: Text(
              '${change.key}: ${change.oldValue} → ${change.newValue}',
            ),
            subtitle: Text(
              '${loc.dateTime(change.changedAt)} · ${change.changedBy}',
            ),
          ),
      ],
    );
  }
}
