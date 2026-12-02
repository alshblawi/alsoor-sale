import 'package:flutter/widgets.dart';

enum ScreenSize { compact, medium, expanded }

abstract final class Breakpoints {
  static const double medium = 600;
  static const double expanded = 840;
  static const double maxContentWidth = 1120;
}

extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;

  ScreenSize get screenSize {
    final width = screenWidth;
    if (width >= Breakpoints.expanded) return ScreenSize.expanded;
    if (width >= Breakpoints.medium) return ScreenSize.medium;
    return ScreenSize.compact;
  }

  bool get isCompact => screenSize == ScreenSize.compact;

  double get horizontalPadding => switch (screenSize) {
    ScreenSize.compact => 20,
    ScreenSize.medium => 32,
    ScreenSize.expanded => 40,
  };

  /// Horizontal padding for scrollables that keeps content centred within
  /// [Breakpoints.maxContentWidth] on wide screens.
  EdgeInsets get contentPadding {
    final available = MediaQuery.sizeOf(this).width;
    final overflow = (available - Breakpoints.maxContentWidth) / 2;
    final inset = overflow > horizontalPadding ? overflow : horizontalPadding;
    return EdgeInsets.symmetric(horizontal: inset);
  }
}

/// Centers [child] and caps its width on large screens.
class MaxWidthBox extends StatelessWidget {
  const MaxWidthBox({
    super.key,
    required this.child,
    this.maxWidth = Breakpoints.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
