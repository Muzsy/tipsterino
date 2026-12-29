import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/browser/install_browser.dart';
import 'package:tipsterino/src/core/browser/installed_page.dart';
import 'package:tipsterino/src/features/settings/domain/install_guide.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

/// Whether the app runs in the browser of a phone, where it can still be put on
/// the home screen.
final isInMobileBrowserProvider = Provider<bool>(
  (_) =>
      kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android) &&
      !isInstalledPage(),
);

final installBrowserProvider = Provider<InstallBrowser>(
  (_) => createInstallBrowser(),
);

/// Puts the website on the home screen with the window of the browser. Where it
/// has none, shows the steps.
Future<void> installPage(BuildContext context, WidgetRef ref) async {
  final browser = ref.read(installBrowserProvider);
  if (browser.canPrompt) {
    final messenger = ScaffoldMessenger.of(context);
    final done = AppLocalizations.of(context)!.settings_install_done;
    try {
      if (await browser.prompt()) {
        messenger.showSnackBar(SnackBar(content: Text(done)));
      }
      return;
    } on Object {
      // The browser took its offer back.
    }
  }
  if (!context.mounted) return;
  final guide = InstallGuide.of(
    browser.userAgent,
    isIOS: defaultTargetPlatform == TargetPlatform.iOS,
  );
  await showDialog<void>(
    context: context,
    builder: (_) => _InstallDialog(guide),
  );
}

class InstallTile extends ConsumerWidget {
  const InstallTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListTile(
    leading: const Icon(Icons.add_to_home_screen),
    title: Text(AppLocalizations.of(context)!.settings_install),
    onTap: () => installPage(context, ref),
  );
}

class _InstallDialog extends StatelessWidget {
  const _InstallDialog(this.guide);

  final InstallGuide guide;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final share = (Icons.ios_share, loc.settings_install_share);
    final steps = switch (guide) {
      InstallGuide.inApp => [
        (Icons.more_horiz, loc.settings_install_in_app_menu),
        (Icons.open_in_browser, loc.settings_install_in_app_open),
      ],
      InstallGuide.android => [
        (Icons.more_vert, loc.settings_install_android_menu),
        (Icons.add_to_home_screen, loc.settings_install_android_add),
      ],
      InstallGuide.safariPageMenu => [
        (Icons.menu, loc.settings_install_page_menu),
        share,
      ],
      InstallGuide.safariDots => [
        (Icons.more_horiz, loc.settings_install_dots),
        share,
      ],
      InstallGuide.safariBottom => [
        (Icons.ios_share, loc.settings_install_share_bottom),
      ],
      InstallGuide.safariTop || InstallGuide.iosChrome => [
        (Icons.ios_share, loc.settings_install_share_top),
      ],
      InstallGuide.iosOther => [
        (Icons.ios_share, loc.settings_install_share_other),
      ],
    };
    final isInApp = guide == InstallGuide.inApp;
    final isIOS = !isInApp && guide != InstallGuide.android;
    if (isIOS) {
      steps.addAll([
        (Icons.add_box_outlined, loc.settings_install_ios_add),
        (Icons.check, loc.settings_install_ios_confirm),
      ]);
    }
    return AlertDialog(
      title: Text(loc.settings_install_title),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          if (isInApp) Text(loc.settings_install_in_app),
          for (final (index, (icon, text)) in steps.indexed)
            _Step(number: index + 1, icon: icon, text: text),
          if (isIOS)
            Text(
              loc.settings_install_ios_sign_in,
              style: TextStyle(color: AppSkin.of(context).palette.muted),
            ),
        ],
      ),
      actions: [
        if (isInApp)
          TextButton(
            onPressed: () => _copyLink(context),
            child: Text(loc.invites_copy),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    );
  }

  Future<void> _copyLink(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final copied = AppLocalizations.of(context)!.invites_copied;
    Navigator.of(context).pop();
    await Clipboard.setData(
      ClipboardData(text: Uri.base.resolve('/').toString()),
    );
    messenger.showSnackBar(SnackBar(content: Text(copied)));
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.icon, required this.text});

  final int number;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    return Row(
      spacing: 12,
      children: [
        // The button to look for, as the phone draws it.
        DecoratedBox(
          decoration: BoxDecoration(
            color: palette.raised,
            border: Border.all(color: palette.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: SizedBox.square(dimension: 48, child: Icon(icon, size: 28)),
        ),
        Expanded(child: Text('$number. $text')),
      ],
    );
  }
}
