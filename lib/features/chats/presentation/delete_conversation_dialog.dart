import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';

/// Asks before hiding a conversation for the signed-in user only.
Future<bool> confirmDeleteConversation(BuildContext context) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.chatDeleteTitle, textAlign: TextAlign.center),
      content: Text(l10n.chatDeleteBody, textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.authCancel),
        ),
        FilledButton(
          key: const Key('chat-delete-confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.chatDelete),
        ),
      ],
    ),
  );
  return confirmed == true;
}
