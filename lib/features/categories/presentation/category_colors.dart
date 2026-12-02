import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../domain/ad_category.dart';

/// Neutral surface behind a category emoji.
Color categoryCardColor(Brightness brightness) => brightness == Brightness.dark
    ? AppPalette.dark.surface
    : AppPalette.light.surface;

/// Thin neutral border around the category well.
Color categoryCardBorder(Brightness brightness) => brightness == Brightness.dark
    ? AppPalette.dark.silver100
    : AppPalette.light.silver100;

/// Earlier per-category hues. Category squares no longer paint these.
Color categoryFill(AdCategory category, Brightness brightness) {
  final pair = switch (category) {
    AdCategory.vehicles => (
      light: const Color(0xFF1E4FD7),
      dark: const Color(0xFFA9C4FF),
    ),
    AdCategory.realEstate => (
      light: const Color(0xFF0C7C6E),
      dark: const Color(0xFF7EE0D2),
    ),
    AdCategory.electronics => (
      light: const Color(0xFF5340E6),
      dark: const Color(0xFFC3B8FF),
    ),
    AdCategory.contracting => (
      light: const Color(0xFF8A5604),
      dark: const Color(0xFFF6C56B),
    ),
    AdCategory.services => (
      light: const Color(0xFF7A3FE0),
      dark: const Color(0xFFD2B6FF),
    ),
    AdCategory.camping => (
      light: const Color(0xFF167A45),
      dark: const Color(0xFF8BE0B0),
    ),
    AdCategory.sports => (
      light: const Color(0xFFC21F32),
      dark: const Color(0xFFFFB1BA),
    ),
    AdCategory.animals => (
      light: const Color(0xFFA8430C),
      dark: const Color(0xFFFFC09A),
    ),
    AdCategory.fashionFamily => (
      light: const Color(0xFFB42368),
      dark: const Color(0xFFFFB3D4),
    ),
    AdCategory.childrensToys => (
      light: const Color(0xFF0E6A4F),
      dark: const Color(0xFF9BE7C8),
    ),
    AdCategory.agriculture => (
      light: const Color(0xFF3F6212),
      dark: const Color(0xFFD9F99D),
    ),
    AdCategory.gifts => (
      light: const Color(0xFFB432B0),
      dark: const Color(0xFFF0B4EE),
    ),
    AdCategory.furniture => (
      light: const Color(0xFF8E5528),
      dark: const Color(0xFFE2B48A),
    ),
    AdCategory.jobs => (
      light: const Color(0xFF1A62A8),
      dark: const Color(0xFF9FD2FF),
    ),
    AdCategory.education => (
      light: const Color(0xFF0B6870),
      dark: const Color(0xFF8EE4EC),
    ),
    AdCategory.digitalStores => (
      light: const Color(0xFF12315C),
      dark: const Color(0xFFB9D4FF),
    ),
    AdCategory.miscellaneous => (
      light: const Color(0xFF5E6A12),
      dark: const Color(0xFFD4E07A),
    ),
  };
  return brightness == Brightness.dark ? pair.dark : pair.light;
}
