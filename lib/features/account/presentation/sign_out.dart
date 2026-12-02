import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_failure.dart';
import '../../auth/presentation/auth_messages.dart';

Future<void> confirmSignOut(BuildContext context, AuthController auth) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.authSignOutTitle),
      content: Text(l10n.authSignOutMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.authCancel),
        ),
        FilledButton(
          key: const Key('menu-confirm-sign-out'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.authSignOut),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  try {
    await auth.signOut();
  } on AuthFailure catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.authFailureMessage(error))),
    );
  }
}
