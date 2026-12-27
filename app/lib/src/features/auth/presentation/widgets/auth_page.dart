import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/app_logo.dart';
import 'package:tipsterino/src/shared/widgets/content_width.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';

/// Frame of the screens before signing in: the logo and the picture of the look
/// above the content, in a wide window the picture is beside it. The content scrolls as a whole, so
/// buttons stay right below what they belong to.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.title,
    this.leading,
    required this.children,
  });

  final String title;
  final Widget? leading;
  final List<Widget> children;

  static const _wideWidth = 900.0;
  static const _maxFormWidth = 480.0;

  /// A lower window needs its height for the fields.
  static const _minHeightForPicture = 640.0;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isWide = size.width >= _wideWidth;
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final hasRoom = !isKeyboardOpen && size.height >= _minHeightForPicture;

    final page = Scaffold(
      appBar: AppBar(leading: leading, title: Text(title)),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              if (!isWide && hasRoom) const LookBanner(height: 120),
              if (hasRoom)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: AppLogo(color: AppSkin.of(context).palette.ink),
                ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxFormWidth),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: children,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Row(
      children: [
        if (isWide) const Expanded(child: LookPanel()),
        // The key keeps what was typed when the window is resized.
        Expanded(
          key: const ValueKey('page'),
          child: PlainAppBar(isPlain: isWide, child: page),
        ),
      ],
    );
  }
}
