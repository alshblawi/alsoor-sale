import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/localization/l10n.dart';

/// Red administration label for the designated support account.
class OfficialRoleLabel extends StatelessWidget {
  const OfficialRoleLabel({super.key});

  static const color = Color(0xFFDC2626);

  @override
  Widget build(BuildContext context) {
    return Text(
      context.l10n.officialAdministration,
      key: const Key('profile-official-role'),
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: color,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

/// The public commercial license number. The document itself is never shown.
class CommercialLicenseLine extends StatelessWidget {
  const CommercialLicenseLine({super.key, required this.number, this.lineKey});

  final String number;
  final Key? lineKey;

  @override
  Widget build(BuildContext context) {
    return Text(
      '${context.l10n.companyLicense}: $number',
      key: lineKey ?? const Key('company-license-number'),
    );
  }
}

/// One-tap copy of a permanent public user number.
class UserNumberLine extends StatelessWidget {
  const UserNumberLine({super.key, required this.number, this.lineKey});

  final int number;
  final Key? lineKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SizedBox(
      width: double.infinity,
      child: TextButton(
        key: lineKey ?? const Key('profile-user-number'),
        style: TextButton.styleFrom(
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsets.symmetric(horizontal: 4),
        ),
        onPressed: () {
          unawaited(Clipboard.setData(ClipboardData(text: '$number')));
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.userIdCopied)));
        },
        child: Row(
          children: [
            const Icon(Icons.copy_rounded, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${l10n.userIdLabel} $number',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
