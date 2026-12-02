import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';

/// A saved profile phone. An empty value draws nothing.
class AdminProfilePhoneLine extends StatelessWidget {
  const AdminProfilePhoneLine({super.key, required this.phone});

  final String? phone;

  @override
  Widget build(BuildContext context) {
    final value = phone?.trim() ?? '';
    if (value.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Text.rich(
        TextSpan(
          style: theme.textTheme.bodyMedium,
          children: [
            TextSpan(text: context.l10n.profilePhoneLabel),
            const TextSpan(text: ' '),
            TextSpan(text: value),
          ],
        ),
        key: const Key('admin-profile-phone'),
      ),
    );
  }
}
