import 'package:flutter/material.dart';

import '../../core/localization/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';

/// Locale-only product name. Arabic shows السور سيل; English shows ALSOOR SALE.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({
    super.key,
    this.fontSize = 18,
    this.color,
    this.accent,
    this.prominent = false,
  });

  final double fontSize;
  final Color? color;
  final Color? accent;

  /// Larger sidebar / title weight.
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final arabic = locale == 'ar';
    final palette = Theme.of(context).extension<AppPalette>();
    final primary = color ?? palette?.textPrimary ?? AppColors.textPrimary;
    final label = l10n.appTitle;
    final size = prominent ? (arabic ? 26.0 : 24.0) : fontSize;
    final style = TextStyle(
      inherit: false,
      fontFamily: arabic ? AppTheme.arabicFont : AppTheme.englishFont,
      fontFamilyFallback: arabic
          ? const [AppTheme.englishFont]
          : const [AppTheme.arabicFont],
      fontSize: size,
      fontWeight: FontWeight.w800,
      color: primary,
      height: 1.15,
      letterSpacing: arabic ? 0 : (prominent ? 0.8 : 0.4),
    );
    return Semantics(
      label: label,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          textAlign: TextAlign.start,
          textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
          style: style,
        ),
      ),
    );
  }
}
