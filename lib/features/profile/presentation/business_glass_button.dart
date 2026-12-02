import 'dart:ui';

import 'package:flutter/material.dart';

/// Centered blue glass action for an owner's business management entry.
class BusinessGlassButton extends StatefulWidget {
  const BusinessGlassButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  static const double height = 56;

  @override
  State<BusinessGlassButton> createState() => _BusinessGlassButtonState();
}

class _BusinessGlassButtonState extends State<BusinessGlassButton> {
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final shape = BorderRadius.circular(18);
    final textColor = dark ? const Color(0xFFF8FBFF) : const Color(0xFF0A2F6B);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1,
        duration: const Duration(milliseconds: 120),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: shape,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1D4ED8).withValues(alpha: dark ? 0.35 : 0.22),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: shape,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: widget.onPressed,
                  onHighlightChanged: (pressed) => setState(() => _pressed = pressed),
                  child: Ink(
                    decoration: BoxDecoration(
                      borderRadius: shape,
                      border: Border.all(
                        color: (dark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8))
                            .withValues(alpha: dark ? 0.7 : 0.45),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: dark
                            ? [
                                const Color(0xFF60A5FA).withValues(alpha: 0.34),
                                const Color(0xFF1E3A8A).withValues(alpha: 0.46),
                              ]
                            : [
                                const Color(0xFF3B82F6).withValues(alpha: 0.30),
                                const Color(0xFF1D4ED8).withValues(alpha: 0.18),
                              ],
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: BusinessGlassButton.height,
                      child: Center(
                        child: Text(
                          widget.label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: textColor,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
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
