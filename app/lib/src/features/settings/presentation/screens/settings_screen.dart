import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/config/app_links.dart';
import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/look_labels.dart';
import 'package:tipsterino/src/shared/widgets/not_configured_notice.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    // Of the app: the one of the menu frame is gone after signing out.
    final messenger = context
        .findRootAncestorStateOfType<ScaffoldMessengerState>()!;
    final message = AppLocalizations.of(context)!.logoutLabel;
    await ref.read(authNotifierProvider.notifier).signOut();
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final display = ref.watch(displaySettingsProvider);
    final displayNotifier = ref.read(displaySettingsProvider.notifier);
    final isConfigured = ref.watch(supabaseConfigProvider).isConfigured;
    final canUseAccount =
        isConfigured &&
        ref.watch(authNotifierProvider).status == AuthStatus.authenticated;

    return Scaffold(
      appBar: AppBar(title: Text(loc.settingsTab)),
      body: ListView(
        children: [
          if (!isConfigured)
            const Padding(
              padding: EdgeInsets.all(16),
              child: NotConfiguredNotice(),
            ),
          _Choice<Locale?>(
            icon: Icons.language,
            title: loc.settings_language,
            value: display.locale,
            options: {
              null: loc.settings_language_system,
              const Locale('hu'): 'Magyar',
              const Locale('en'): 'English',
            },
            onChanged: displayNotifier.setLocale,
          ),
          _Choice<AppLook>(
            icon: Icons.palette_outlined,
            title: loc.settings_look,
            value: display.look,
            options: {
              for (final look in AppLook.values) look: loc.lookName(look),
            },
            onChanged: displayNotifier.setLook,
          ),
          _Choice<ThemeMode>(
            icon: Icons.dark_mode_outlined,
            title: loc.settings_theme,
            value: display.themeMode,
            options: {
              ThemeMode.system: loc.settings_theme_system,
              ThemeMode.light: loc.settings_theme_light,
              ThemeMode.dark: loc.settings_theme_dark,
            },
            onChanged: displayNotifier.setThemeMode,
          ),
          const Divider(),
          if (canUseAccount) const _PrivateProfileSwitch(),
          ListTile(
            leading: const Icon(Icons.block),
            title: Text(loc.safety_blocked_users),
            trailing: const Icon(Icons.chevron_right),
            enabled: canUseAccount,
            onTap: () => context.pushNamed('blockedUsers'),
          ),
          const Divider(),
          for (final (icon, label, address) in [
            (Icons.description_outlined, loc.settings_terms, AppLinks.terms),
            (
              Icons.privacy_tip_outlined,
              loc.settings_privacy,
              AppLinks.privacy,
            ),
            (
              Icons.mail_outline,
              loc.settings_contact,
              AppLinks.contactEmail.isEmpty
                  ? ''
                  : 'mailto:${AppLinks.contactEmail}',
            ),
          ])
            if (address.isNotEmpty)
              ListTile(
                leading: Icon(icon),
                title: Text(label),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => launchUrl(
                  Uri.parse(address),
                  mode: LaunchMode.externalApplication,
                ),
              ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(loc.logoutLabel),
            enabled: canUseAccount,
            onTap: () => _signOut(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever),
            title: Text(loc.delete_account_title),
            trailing: const Icon(Icons.chevron_right),
            enabled: canUseAccount,
            onTap: () => context.pushNamed('deleteAccount'),
          ),
        ],
      ),
    );
  }
}

class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.icon,
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(options[value] ?? ''),
    onTap: () => showDialog<void>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(title),
        children: [
          for (final MapEntry(key: option, value: label) in options.entries)
            ListTile(
              title: Text(label),
              selected: option == value,
              trailing: option == value ? const Icon(Icons.check) : null,
              onTap: () {
                Navigator.of(context).pop();
                onChanged(option);
              },
            ),
        ],
      ),
    ),
  );
}

class _PrivateProfileSwitch extends ConsumerStatefulWidget {
  const _PrivateProfileSwitch();

  @override
  ConsumerState<_PrivateProfileSwitch> createState() =>
      _PrivateProfileSwitchState();
}

class _PrivateProfileSwitchState extends ConsumerState<_PrivateProfileSwitch> {
  /// The value being saved, null otherwise.
  bool? _saving;

  Future<void> _save(bool isPrivate) async {
    setState(() => _saving = isPrivate);
    try {
      await ref
          .read(profileRepositoryProvider)!
          .setPrivate(isPrivate: isPrivate);
      if (!mounted) return;
      final _ = await ref.refresh(profileProvider(null).future);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.settings_save_error),
        ),
      );
    }
    if (mounted) setState(() => _saving = null);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final profile = ref.watch(profileProvider(null)).valueOrNull;
    return SwitchListTile(
      secondary: const Icon(Icons.lock_outline),
      title: Text(loc.settings_private_profile),
      subtitle: Text(loc.settings_private_profile_info),
      value: _saving ?? profile?.isPrivate ?? false,
      onChanged: profile == null || _saving != null ? null : _save,
    );
  }
}
