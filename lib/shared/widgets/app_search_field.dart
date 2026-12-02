import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import 'pressable.dart';

/// Rounded silver search field.
///
/// When [onTap] is provided the field is read-only and acts as a button
/// (e.g. the Home screen entry point into the Search screen).
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.hintText,
    this.controller,
    this.onTap,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.trailing,
    this.radius = AppRadii.mdAll,
    this.borderColor,
    this.shadows,
    this.prominent = false,
  });

  final String hintText;
  final TextEditingController? controller;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final Widget? trailing;
  final BorderRadius radius;

  /// Home can pass a quieter edge. Other screens keep the ice border.
  final Color? borderColor;

  /// Home can pass a deeper resting shadow. Other screens keep [AppShadows.subtle].
  final List<BoxShadow>? shadows;

  /// Home search: taller field with a navy search medallion.
  /// The search screen keeps the plain field.
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final decoration = BoxDecoration(
      color: context.palette.surface,
      borderRadius: radius,
      border: Border.all(color: borderColor ?? const Color(0xFFE6E6E6)),
      boxShadow: shadows ?? AppShadows.subtle,
    );

    if (onTap != null) {
      return Pressable(
        onTap: onTap,
        pressedScale: 0.98,
        semanticLabel: hintText,
        child: Container(
          height: prominent ? 64 : 52,
          padding: prominent
              ? const EdgeInsetsDirectional.fromSTEB(8, 8, 18, 8)
              : const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: decoration,
          child: Row(
            children: [
              if (prominent)
                const DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0xFF000000),
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(
                      Icons.search_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                )
              else
                Icon(Icons.search_rounded, color: context.palette.textTertiary),
              SizedBox(width: prominent ? 14 : AppSpacing.sm),
              Expanded(
                child: ExcludeSemantics(
                  child: Text(
                    hintText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: (prominent
                            ? theme.textTheme.titleMedium
                            : theme.textTheme.bodyLarge)
                        ?.copyWith(
                          color: prominent
                              ? context.palette.textSecondary
                              : context.palette.textTertiary,
                          fontWeight: prominent ? FontWeight.w600 : null,
                        ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (prominent) {
      return DecoratedBox(
        decoration: decoration,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              const SizedBox(width: 8),
              const DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFF000000),
                  shape: BoxShape.circle,
                ),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(
                    Icons.search_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  autofocus: autofocus,
                  onChanged: onChanged,
                  onSubmitted: onSubmitted,
                  textInputAction: TextInputAction.search,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: context.palette.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle: theme.textTheme.titleMedium?.copyWith(
                      color: context.palette.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsetsDirectional.fromSTEB(
                      14,
                      18,
                      18,
                      18,
                    ),
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: decoration,
      child: TextField(
        controller: controller,
        autofocus: autofocus,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hintText,
          fillColor: Colors.transparent,
          prefixIcon: Icon(
            Icons.search_rounded,
            color: context.palette.textTertiary,
          ),
          suffixIcon: trailing,
          contentPadding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md,
            horizontal: AppSpacing.md,
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: AppRadii.mdAll,
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
