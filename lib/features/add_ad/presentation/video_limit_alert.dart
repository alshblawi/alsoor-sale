import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';

/// Shown as soon as a selected video is longer than 30 seconds.
Future<void> showVideoTooLongAlert(BuildContext context) {
  final l10n = context.l10n;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      content: Text(l10n.addAdVideoTooLong),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(l10n.authCancel),
        ),
      ],
    ),
  );
}
