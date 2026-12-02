import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Silver palette for one brightness. Screens read this instead of fixed colors
/// so Light and Dark stay consistent.
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.silver50,
    required this.silver100,
    required this.silver200,
    required this.silver300,
    required this.silver400,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.graphite,
    required this.onGraphite,
    required this.accent,
    required this.success,
    required this.error,
    required this.hairline,
    required this.silverGradient,
    required this.heroGradient,
  });

  static const AppPalette light = AppPalette(
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceMuted: AppColors.surfaceMuted,
    silver50: AppColors.silver50,
    silver100: AppColors.silver100,
    silver200: AppColors.silver200,
    silver300: AppColors.silver300,
    silver400: AppColors.silver400,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textTertiary: AppColors.textTertiary,
    graphite: AppColors.graphite,
    onGraphite: Colors.white,
    accent: AppColors.accent,
    success: AppColors.success,
    error: AppColors.error,
    hairline: AppColors.hairline,
    silverGradient: AppColors.silverGradient,
    heroGradient: AppColors.heroGradient,
  );

  /// Dark surfaces. Light mode stays the white palette above.
  static const AppPalette dark = AppPalette(
    background: Color(0xFF0B0B0D),
    surface: Color(0xFF18181B),
    surfaceMuted: Color(0xFF18181B),
    silver50: Color(0xFF141417),
    silver100: Color(0xFF2A2A2E),
    silver200: Color(0xFF3A3A3F),
    silver300: Color(0xFF5C5C63),
    silver400: Color(0xFFA1A1AA),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFC7C7CC),
    textTertiary: Color(0xFF8E8E93),
    graphite: Color(0xFFFFFFFF),
    onGraphite: Color(0xFF000000),
    accent: Color(0xFFFFFFFF),
    success: Color(0xFF34C759),
    error: Color(0xFFFF453A),
    hairline: Color(0xFF2A2A2E),
    silverGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF18181B), Color(0xFF18181B)],
    ),
    heroGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF0B0B0D), Color(0xFF18181B)],
    ),
  );

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color silver50;
  final Color silver100;
  final Color silver200;
  final Color silver300;
  final Color silver400;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color graphite;
  final Color onGraphite;
  final Color accent;
  final Color success;
  final Color error;
  final Color hairline;
  final LinearGradient silverGradient;
  final LinearGradient heroGradient;

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? silver50,
    Color? silver100,
    Color? silver200,
    Color? silver300,
    Color? silver400,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? graphite,
    Color? onGraphite,
    Color? accent,
    Color? success,
    Color? error,
    Color? hairline,
    LinearGradient? silverGradient,
    LinearGradient? heroGradient,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      silver50: silver50 ?? this.silver50,
      silver100: silver100 ?? this.silver100,
      silver200: silver200 ?? this.silver200,
      silver300: silver300 ?? this.silver300,
      silver400: silver400 ?? this.silver400,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      graphite: graphite ?? this.graphite,
      onGraphite: onGraphite ?? this.onGraphite,
      accent: accent ?? this.accent,
      success: success ?? this.success,
      error: error ?? this.error,
      hairline: hairline ?? this.hairline,
      silverGradient: silverGradient ?? this.silverGradient,
      heroGradient: heroGradient ?? this.heroGradient,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      silver50: Color.lerp(silver50, other.silver50, t)!,
      silver100: Color.lerp(silver100, other.silver100, t)!,
      silver200: Color.lerp(silver200, other.silver200, t)!,
      silver300: Color.lerp(silver300, other.silver300, t)!,
      silver400: Color.lerp(silver400, other.silver400, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      graphite: Color.lerp(graphite, other.graphite, t)!,
      onGraphite: Color.lerp(onGraphite, other.onGraphite, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      success: Color.lerp(success, other.success, t)!,
      error: Color.lerp(error, other.error, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      silverGradient: LinearGradient.lerp(
        silverGradient,
        other.silverGradient,
        t,
      )!,
      heroGradient: LinearGradient.lerp(heroGradient, other.heroGradient, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
