import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/widgets/app_back_button.dart';
import 'app_colors.dart';
import 'app_palette.dart';
import 'app_tokens.dart';

abstract final class AppTheme {
  static const arabicFont = 'Tajawal';
  static const englishFont = 'Manrope';

  static ThemeData light([Locale locale = const Locale('en')]) =>
      _build(AppPalette.light, Brightness.light, locale);

  static ThemeData dark([Locale locale = const Locale('en')]) =>
      _build(AppPalette.dark, Brightness.dark, locale);

  /// Selected tabs are black in light mode and white in dark mode.
  static Color _navigationInk(Brightness brightness) =>
      brightness == Brightness.dark ? Colors.white : Colors.black;

  static String fontFamily(Locale locale) =>
      locale.languageCode == 'ar' ? arabicFont : englishFont;

  static List<String> fontFallback(Locale locale) =>
      locale.languageCode == 'ar' ? const [englishFont] : const [arabicFont];

  static SystemUiOverlayStyle overlay(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: dark
          ? const Color(0xFF0B0B0D)
          : Colors.white,
      systemNavigationBarIconBrightness: dark
          ? Brightness.light
          : Brightness.dark,
    );
  }

  static ThemeData _build(
    AppPalette palette,
    Brightness brightness,
    Locale locale,
  ) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: palette.graphite,
      onPrimary: palette.onGraphite,
      secondary: palette.accent,
      onSecondary: brightness == Brightness.dark ? Colors.black : Colors.white,
      error: palette.error,
      onError: Colors.white,
      surface: palette.surface,
      onSurface: palette.textPrimary,
      onSurfaceVariant: palette.textSecondary,
      surfaceContainerLowest: palette.surface,
      surfaceContainerLow: palette.surfaceMuted,
      surfaceContainer: palette.silver50,
      surfaceContainerHigh: palette.silver100,
      surfaceContainerHighest: palette.silver200,
      outline: palette.silver300,
      outlineVariant: palette.silver100,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.background,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      extensions: [palette],
    );

    final textTheme = _textTheme(
      base.textTheme,
      palette,
      fontFamily(locale),
      fontFallback(locale),
    );

    return base.copyWith(
      textTheme: textTheme,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leadingWidth: AppBackButton.slotWidth,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          height: 1.15,
        ),
        systemOverlayStyle: overlay(brightness),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.surface.withValues(alpha: 0.94),
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        elevation: 0,
        // Tight enough that the icons and labels sit low in the bar. The
        // home-indicator inset is added by the bar's own safe area.
        height: 56,
        labelPadding: const EdgeInsets.only(top: 2),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            color: selected ? _navigationInk(brightness) : palette.textTertiary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? _navigationInk(brightness) : palette.textTertiary,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: palette.surface,
        indicatorColor: Colors.transparent,
        selectedIconTheme: IconThemeData(color: _navigationInk(brightness)),
        unselectedIconTheme: IconThemeData(color: palette.textTertiary),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: _navigationInk(brightness),
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: palette.textTertiary,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shadowColor: brightness == Brightness.dark
            ? const Color(0x66000000)
            : const Color(0x14000000),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: brightness == Brightness.dark
                ? palette.silver100
                : const Color(0xFFE6E6E6),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.graphite,
          foregroundColor: palette.onGraphite,
          elevation: 0,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.textPrimary,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          side: BorderSide(
            color: brightness == Brightness.dark
                ? palette.silver200
                : const Color(0xFFE6E6E6),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(AppColors.controlThumb),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.controlActive;
          }
          return AppColors.controlInactive;
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.controlActive,
        inactiveTrackColor: AppColors.controlInactive,
        thumbColor: AppColors.controlThumb,
        overlayColor: Color(0x2922C55E),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.accent,
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surface,
        hintStyle: textTheme.bodyLarge?.copyWith(color: palette.textTertiary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: brightness == Brightness.dark
                ? palette.silver200
                : const Color(0xFFE6E6E6),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: brightness == Brightness.dark
                ? palette.silver200
                : const Color(0xFFE6E6E6),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.accent, width: 1.6),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.hairline,
        thickness: 0.5,
        space: 0.5,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: palette.textPrimary,
        titleTextStyle: textTheme.bodyLarge,
        subtitleTextStyle: textTheme.bodyMedium?.copyWith(
          color: palette.textSecondary,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.xl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surface,
        selectedColor: AppColors.controlActive,
        checkmarkColor: AppColors.controlThumb,
        secondaryLabelStyle: textTheme.labelLarge?.copyWith(
          color: AppColors.controlThumb,
          fontWeight: FontWeight.w700,
        ),
        side: BorderSide(
          color: brightness == Brightness.dark
              ? palette.silver200
              : const Color(0xFFE6E6E6),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        labelStyle: textTheme.labelLarge,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: palette.graphite,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: palette.onGraphite,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: palette.surface,
          selectedBackgroundColor: palette.graphite,
          selectedForegroundColor: palette.onGraphite,
          foregroundColor: palette.textSecondary,
          side: BorderSide(color: palette.silver100),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.controlActive;
          }
          return Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll(AppColors.controlThumb),
        side: const BorderSide(color: AppColors.controlInactive),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.controlActive;
          }
          return AppColors.controlInactive;
        }),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: palette.accent),
    );
  }

  static TextTheme _textTheme(
    TextTheme base,
    AppPalette palette,
    String fontFamily,
    List<String> fontFallback,
  ) {
    final themed = base.apply(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFallback,
    );
    return themed.copyWith(
      displaySmall: themed.displaySmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        color: palette.textPrimary,
      ),
      headlineMedium: themed.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        color: palette.textPrimary,
      ),
      headlineSmall: themed.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: palette.textPrimary,
      ),
      titleLarge: themed.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: palette.textPrimary,
      ),
      titleMedium: themed.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: palette.textPrimary,
      ),
      titleSmall: themed.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: palette.textPrimary,
      ),
      bodyLarge: themed.bodyLarge?.copyWith(
        color: palette.textPrimary,
        letterSpacing: -0.1,
      ),
      bodyMedium: themed.bodyMedium?.copyWith(color: palette.textSecondary),
      bodySmall: themed.bodySmall?.copyWith(color: palette.textTertiary),
      labelLarge: themed.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}
