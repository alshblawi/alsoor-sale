import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';

/// Asks before a back gesture or the back arrow discards unsaved text.
Future<bool> confirmLeaveDraft(BuildContext context) async {
  final l10n = context.l10n;
  final leave = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.leaveDraftTitle, textAlign: TextAlign.center),
      content: Text(l10n.leaveDraftBody, textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          key: const Key('leave-draft-stay'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.leaveDraftStay),
        ),
        FilledButton(
          key: const Key('leave-draft-leave'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.leaveDraftLeave),
        ),
      ],
    ),
  );
  return leave ?? false;
}
