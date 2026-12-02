import 'package:flutter/material.dart';

import '../../core/localization/l10n.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';

/// Shared field chrome for forms that must stay readable in light and dark.
InputDecoration appFieldDecoration(
  BuildContext context, {
  String? labelText,
  String? helperText,
}) {
  final palette = context.palette;
  final dark = Theme.of(context).brightness == Brightness.dark;
  final fill = dark ? palette.silver50 : const Color(0xFFFFFFFF);
  final idle = dark ? palette.silver200 : const Color(0xFFE6E6E6);
  OutlineInputBorder edge(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return InputDecoration(
    labelText: labelText,
    helperText: helperText,
    helperMaxLines: 3,
    floatingLabelBehavior: labelText == null
        ? FloatingLabelBehavior.never
        : FloatingLabelBehavior.always,
    filled: true,
    fillColor: fill,
    alignLabelWithHint: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: edge(idle),
    enabledBorder: edge(idle),
    disabledBorder: edge(palette.silver100),
    focusedBorder: edge(palette.accent, 1.6),
    errorBorder: edge(palette.error),
    focusedErrorBorder: edge(palette.error, 1.6),
  );
}

/// Persistent name plus a required or optional marker.
class AppFieldCaption extends StatelessWidget {
  const AppFieldCaption({
    super.key,
    required this.label,
    required this.requiredField,
    this.showRequirement = true,
  });

  final String label;
  final bool requiredField;

  /// Hides the requirement marker until the form asks for it.
  final bool showRequirement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final l10n = context.l10n;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Wrap(
        spacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            label,
            textAlign: TextAlign.start,
            style: theme.textTheme.titleSmall,
          ),
          if (showRequirement)
            Text(
              requiredField ? l10n.fieldRequired : l10n.fieldOptional,
              style: theme.textTheme.labelSmall?.copyWith(
                color: requiredField ? palette.error : palette.textTertiary,
              ),
            ),
        ],
      ),
    );
  }
}

class AppFormSection extends StatelessWidget {
  const AppFormSection({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.xs),
      child: Text(
        title,
        textAlign: TextAlign.start,
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }
}
