import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../shared/widgets/blue_verified_badge.dart';

/// Shared frosted profile action. Both profile actions use this size.
class GlassProfileButton extends StatelessWidget {
  const GlassProfileButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.icon,
    this.buttonKey,
  });

  final String label;
  final VoidCallback onPressed;
  final Widget icon;
  final Key? buttonKey;

  static const double height = 48;
  static const double radius = 18;
  static const double iconSize = 22;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final dark = theme.brightness == Brightness.dark;
    final shape = BorderRadius.circular(radius);
    final fill = dark
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.white.withValues(alpha: 0.58);
    final border = dark
        ? Colors.white.withValues(alpha: 0.28)
        : const Color(0xCCFFFFFF);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.22 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Material(
            color: fill,
            shape: RoundedRectangleBorder(
              borderRadius: shape,
              side: BorderSide(color: border, width: 1),
            ),
            child: InkWell(
              key: buttonKey,
              onTap: onPressed,
              child: SizedBox(
                width: double.infinity,
                height: height,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      IconTheme(
                        data: const IconThemeData(size: iconSize),
                        child: icon,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Glass verification request. It opens the identity request, not a badge.
class VerifyAccountButton extends StatelessWidget {
  const VerifyAccountButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GlassProfileButton(
      buttonKey: const Key('request-verification'),
      label: label,
      onPressed: onPressed,
      icon: const BlueVerifiedBadge(size: GlassProfileButton.iconSize),
    );
  }
}
