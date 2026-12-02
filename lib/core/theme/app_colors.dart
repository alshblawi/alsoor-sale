import 'package:flutter/material.dart';

/// Ice page, white cards, and navy ink shared by every screen.
abstract final class AppColors {
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFFFFFFF);

  static const Color silver50 = Color(0xFFF2F2F5);
  static const Color silver100 = Color(0xFFE8E8ED);
  static const Color silver200 = Color(0xFFD2D2D7);
  static const Color silver300 = Color(0xFFB8B8BF);
  static const Color silver400 = Color(0xFF8E8E93);

  static const Color textPrimary = Color(0xFF000000);
  static const Color textSecondary = Color(0xFF3A3A3C);
  static const Color textTertiary = Color(0xFF8E8E93);

  static const Color graphite = Color(0xFF000000);
  static const Color accent = Color(0xFF000000);
  static const Color success = Color(0xFF34C759);

  /// On state for switches, checks, radios, and selected options.
  static const Color controlActive = Color(0xFF22C55E);

  /// Off state for those same controls. Visible on light and dark surfaces.
  static const Color controlInactive = Color(0xFF9CA3AF);

  /// Thumb, check, and selected icon sitting on [controlActive] or [controlInactive].
  static const Color controlThumb = Color(0xFFFFFFFF);
  static const Color error = Color(0xFFFF3B30);

  static const Color hairline = Color(0x1F000000);

  static const LinearGradient silverGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
  );
}
