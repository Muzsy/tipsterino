import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/profile/presentation/widgets/avatar_picker.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/not_configured_notice.dart';
import 'package:tipsterino/src/features/auth/presentation/state/signup_wizard_provider.dart';

class SignUpWizardStep2 extends StatelessWidget {
  const SignUpWizardStep2({
    super.key,
    required this.state,
    required this.loc,
    required this.isOffline,
    required this.nicknameController,
    required this.onAvatarSelected,
  });

  final SignupWizardState state;
  final AppLocalizations loc;
  final bool isOffline;
  final TextEditingController nicknameController;
  final ValueChanged<String> onAvatarSelected;

  @override
  Widget build(BuildContext context) {
    final statusWidget = _buildNicknameStatus(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: nicknameController,
          decoration: InputDecoration(
            labelText: loc.auth_nickname_label,
            helperText: loc.auth_nickname_help,
            errorText: _nicknameFieldError(),
          ),
          textCapitalization: TextCapitalization.none,
          keyboardType: TextInputType.text,
          autocorrect: false,
        ),
        if (statusWidget != null) ...[const SizedBox(height: 8), statusWidget],
        const SizedBox(height: 24),
        Text(
          loc.auth_avatar_label,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        AvatarChoices(
          nickname: state.nickname,
          selected: state.avatarKey,
          onSelected: onAvatarSelected,
        ),
        if (isOffline) ...[
          const SizedBox(height: 24),
          const NotConfiguredNotice(),
        ],
      ],
    );
  }

  Widget? _buildNicknameStatus(BuildContext context) {
    final status = state.nicknameStatus;
    final scheme = Theme.of(context).colorScheme;
    switch (status) {
      case NicknameAvailabilityStatus.tooShort:
        return Text(
          loc.auth_nickname_too_short,
          style: TextStyle(color: scheme.error),
        );
      case NicknameAvailabilityStatus.checking:
        return Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Text(loc.auth_nickname_checking),
          ],
        );
      case NicknameAvailabilityStatus.available:
        return Row(
          children: [
            Icon(
              Icons.check_circle,
              color: AppSkin.of(context).palette.success,
              size: 18,
            ),
            const SizedBox(width: 6),
            Text(
              loc.auth_nickname_available,
              style: TextStyle(color: AppSkin.of(context).palette.success),
            ),
          ],
        );
      case NicknameAvailabilityStatus.unavailable:
        return Text(
          loc.auth_nickname_unavailable,
          style: TextStyle(color: scheme.error),
        );
      case NicknameAvailabilityStatus.error:
        return Text(
          loc.auth_nickname_error,
          style: TextStyle(color: scheme.error),
        );
      default:
        return null;
    }
  }

  String? _nicknameFieldError() {
    if (state.nicknameStatus == NicknameAvailabilityStatus.invalid) {
      return loc.auth_nickname_help;
    }
    if (state.nicknameStatus == NicknameAvailabilityStatus.error) {
      return loc.auth_nickname_error;
    }
    return null;
  }
}
