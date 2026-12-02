import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';

/// Marks a required field without repeating "this field is required".
const String fieldHighlight = '\u200b';

/// One required field that is still empty. Optional fields are never added.
class MissingField {
  const MissingField({required this.key, required this.name});

  final String key;
  final String name;
}

/// Empty required fields use [fieldHighlight]. A filled but invalid value
/// keeps its specific message.
String? requiredFieldError({
  required bool empty,
  required bool listed,
  required String? invalidMessage,
}) {
  if (invalidMessage == null) return null;
  if (empty && listed) return fieldHighlight;
  return invalidMessage;
}

class MissingFieldsNotice extends StatelessWidget {
  const MissingFieldsNotice({super.key, required this.names});

  final List<String> names;

  @override
  Widget build(BuildContext context) {
    if (names.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final error = context.palette.error;
    return Container(
      key: const Key('missing-required-fields'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: error.withValues(alpha: 0.08),
        borderRadius: AppRadii.mdAll,
        border: Border.all(color: error.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.addAdMissingFields,
            textAlign: TextAlign.start,
            style: theme.textTheme.titleSmall?.copyWith(color: error),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final name in names)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                name,
                textAlign: TextAlign.start,
                style: theme.textTheme.bodyMedium?.copyWith(color: error),
              ),
            ),
        ],
      ),
    );
  }
}
