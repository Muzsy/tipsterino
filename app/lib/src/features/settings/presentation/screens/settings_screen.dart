import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/config/app_links.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/features/admin/domain/staff_status.dart';
import 'package:tipsterino/src/features/admin/presentation/state/admin_providers.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/guide/guide.dart';
import 'package:tipsterino/src/features/match_feed/presentation/state/match_feed_providers.dart';
import 'package:tipsterino/src/features/membership/membership.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/tip_helper/tip_helper.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/look_labels.dart';
import 'package:tipsterino/src/shared/widgets/not_configured_notice.dart';

import '../widgets/install_tile.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    // Of the app: the one of the menu frame is gone after signing out.
    final messenger = context
        .findRootAncestorStateOfType<ScaffoldMessengerState>()!;
    final message = AppLocalizations.of(context)!.logoutLabel;
    await ref.read(pushProvider.notifier).forgetBrowser();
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
    final isSignedIn =
        ref.watch(authNotifierProvider).status == AuthStatus.authenticated;
    final canUseAccount = isConfigured && isSignedIn;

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
          if (ref.watch(tipHelperEnabledProvider))
            SwitchListTile(
              secondary: const Icon(Icons.assignment_outlined),
              title: Text(loc.tip_helper_title),
              subtitle: Text(loc.tip_helper_info),
              value: ref.watch(tipHelperWantedProvider).valueOrNull ?? true,
              onChanged: (isWanted) => ref
                  .read(tipHelperWantedProvider.notifier)
                  .set(isWanted: isWanted),
            ),
          if (ref.watch(isInMobileBrowserProvider)) const InstallTile(),
          if (isSignedIn && ref.watch(guideEnabledProvider))
            ListTile(
              leading: const Icon(Icons.explore_outlined),
              title: Text(loc.guide_title),
              subtitle: Text(loc.guide_hint),
              onTap: ref.read(guideProvider.notifier).start,
            ),
          if (canUseAccount) const _PushSwitch(),
          if (canUseAccount) const _GamePushSwitches(),
          const Divider(),
          if (isSignedIn)
            if (ref.watch(staffStatusProvider).valueOrNull case StaffStatus(
              isStaff: true,
              :final openReports,
              :final unsentEmails,
            ))
              ListTile(
                leading: const Icon(Icons.admin_panel_settings_outlined),
                title: Text(loc.admin_title),
                trailing: Badge.count(
                  count: openReports + unsentEmails,
                  isLabelVisible: openReports + unsentEmails > 0,
                  child: const Icon(Icons.chevron_right),
                ),
                onTap: () => context.pushNamed('admin'),
              ),
          if (ref.watch(membershipProvider).valueOrNull != null)
            ListTile(
              leading: const Icon(Icons.card_membership),
              title: Text(loc.membership_title),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.pushNamed('membership'),
            ),
          if (canUseAccount) const _PrivateProfileSwitch(),
          if (ref.watch(isMatchFeedOnProvider)) const _TipsSharedSwitch(),
          ListTile(
            leading: const Icon(Icons.block),
            title: Text(loc.safety_blocked_users),
            trailing: const Icon(Icons.chevron_right),
            enabled: canUseAccount,
            onTap: () => context.pushNamed('blockedUsers'),
          ),
          const Divider(),
          for (final (icon, label, address) in [
            (
              Icons.description_outlined,
              loc.settings_terms,
              AppLinks.termsFor(loc.localeName),
            ),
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

class _PrivateProfileSwitch extends ConsumerWidget {
  const _PrivateProfileSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    return _SavedSwitch(
      icon: Icons.lock_outline,
      title: loc.settings_private_profile,
      info: loc.settings_private_profile_info,
      value: ref.watch(profileProvider(null)).valueOrNull?.isPrivate,
      save: (isPrivate) async {
        await ref
            .read(profileRepositoryProvider)!
            .setPrivate(isPrivate: isPrivate);
        if (!context.mounted) return;
        final _ = await ref.refresh(profileProvider(null).future);
      },
    );
  }
}

class _TipsSharedSwitch extends ConsumerWidget {
  const _TipsSharedSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    return _SavedSwitch(
      icon: Icons.visibility_outlined,
      title: loc.settings_tips_shared,
      info: loc.settings_tips_shared_info,
      value: ref.watch(tipsSharedProvider).valueOrNull,
      save: (isShared) async {
        await ref
            .read(matchFeedRepositoryProvider)!
            .setTipsShared(isShared: isShared);
        if (!context.mounted) return;
        final _ = await ref.refresh(tipsSharedProvider.future);
      },
    );
  }
}

/// Notifications while the website is closed.
class _PushSwitch extends ConsumerWidget {
  const _PushSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final status = ref.watch(pushProvider).valueOrNull;
    if (status == null || status == PushStatus.unavailable) {
      // An iPhone can do it only on a page opened from the home screen.
      final canInstall =
          defaultTargetPlatform == TargetPlatform.iOS &&
          ref.watch(isInMobileBrowserProvider) &&
          ref.watch(appSettingsProvider).valueOrNull?['push_enabled'] == 1;
      if (!canInstall) return const SizedBox.shrink();
      return ListTile(
        leading: const Icon(Icons.notifications_active_outlined),
        title: Text(loc.settings_push),
        subtitle: Text(loc.settings_push_install),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => installPage(context, ref),
      );
    }
    final isBlocked = status == PushStatus.blocked;
    final notifier = ref.read(pushProvider.notifier);
    return _SavedSwitch(
      icon: Icons.notifications_active_outlined,
      title: loc.settings_push,
      info: isBlocked ? loc.settings_push_blocked : loc.settings_push_info,
      value: isBlocked ? null : status == PushStatus.on,
      save: (isOn) => isOn ? notifier.turnOn() : notifier.turnOff(),
    );
  }
}

/// Which notifications about the own game to get, once they are on here.
class _GamePushSwitches extends ConsumerWidget {
  const _GamePushSwitches();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final preferences = ref.watch(pushPreferencesProvider).valueOrNull;
    if (preferences == null) return const SizedBox.shrink();
    Future<void> save({bool? tickets, bool? reminders}) async {
      await ref
          .read(pushRepositoryProvider)!
          .setPreferences(tickets: tickets, reminders: reminders);
      if (!context.mounted) return;
      final _ = await ref.refresh(pushPreferencesProvider.future);
    }

    return Column(
      children: [
        _SavedSwitch(
          icon: Icons.receipt_long_outlined,
          title: loc.settings_push_tickets,
          info: loc.settings_push_tickets_info,
          value: preferences.tickets,
          save: (isOn) => save(tickets: isOn),
        ),
        _SavedSwitch(
          icon: Icons.alarm,
          title: loc.settings_push_reminders,
          info: loc.settings_push_reminders_info,
          value: preferences.reminders,
          save: (isOn) => save(reminders: isOn),
        ),
      ],
    );
  }
}

/// A switch whose value is on the server.
class _SavedSwitch extends StatefulWidget {
  const _SavedSwitch({
    required this.icon,
    required this.title,
    required this.info,
    required this.value,
    required this.save,
  });

  final IconData icon;
  final String title;
  final String info;

  /// Null while unknown.
  final bool? value;

  /// Saves the new value and loads it again.
  final Future<void> Function(bool value) save;

  @override
  State<_SavedSwitch> createState() => _SavedSwitchState();
}

class _SavedSwitchState extends State<_SavedSwitch> {
  /// The value being saved, null otherwise.
  bool? _saving;

  Future<void> _save(bool value) async {
    setState(() => _saving = value);
    try {
      await widget.save(value);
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
  Widget build(BuildContext context) => SwitchListTile(
    secondary: Icon(widget.icon),
    title: Text(widget.title),
    subtitle: Text(widget.info),
    value: _saving ?? widget.value ?? false,
    onChanged: widget.value == null || _saving != null ? null : _save,
  );
}
