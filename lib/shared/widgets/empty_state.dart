import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import 'fade_slide_in.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryActionLabel,
    this.secondaryOnAction,
    this.compact = false,
    this.emoji,
    this.mark,
  }) : assert(icon != null || emoji != null || mark != null);

  final IconData? icon;

  /// Native mark used instead of [icon] when a category has an emoji.
  final String? emoji;

  /// Photographic or other widget used instead of [icon] and [emoji].
  final Widget? mark;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryActionLabel;
  final VoidCallback? secondaryOnAction;

  /// Uses tighter spacing for inline sections (e.g. on the Home screen).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final iconBoxSize = compact ? 56.0 : 88.0;

    return FadeSlideIn(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: compact ? AppSpacing.xl : AppSpacing.xxxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: iconBoxSize,
              height: iconBoxSize,
              decoration: BoxDecoration(
                gradient: context.palette.silverGradient,
                shape: BoxShape.circle,
                border: Border.all(color: context.palette.silver100),
                boxShadow: AppShadows.subtle,
              ),
              child: mark != null
                  ? Center(child: mark)
                  : emoji == null
                  ? Icon(
                      icon!,
                      size: iconBoxSize * 0.42,
                      color: context.palette.silver400,
                    )
                  : Center(
                      child: Text(
                        emoji!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          inherit: false,
                          fontSize: iconBoxSize * 0.42,
                          height: 1,
                        ),
                      ),
                    ),
            ),
            SizedBox(height: compact ? AppSpacing.md : AppSpacing.xl),
            Text(
              title,
              textAlign: TextAlign.center,
              style: compact
                  ? theme.textTheme.titleMedium
                  : theme.textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.xl),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
            if (secondaryActionLabel != null && secondaryOnAction != null)
              TextButton(
                onPressed: secondaryOnAction,
                child: Text(secondaryActionLabel!),
              ),
          ],
        ),
      ),
    );
  }
}
