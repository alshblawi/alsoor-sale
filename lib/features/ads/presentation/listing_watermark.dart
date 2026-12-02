import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Corner mark drawn over a listing photo. It does not change the file.
class ListingImageWatermark extends StatelessWidget {
  const ListingImageWatermark({super.key});

  static const label = 'ALSOOR | السور';
  static const logoAsset = 'assets/icons/alsoor_icon.png';

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: IgnorePointer(child: LayoutBuilder(builder: _mark)),
    );
  }

  static Widget _mark(BuildContext context, BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final compact = !width.isFinite || width < 280;
    const scale = 1.35;
    final logo = (compact ? 13.0 : 18.0) * scale;
    final font = (compact ? 9.0 : 12.0) * scale;
    final inset = compact ? 4.0 : 12.0;
    return Padding(
      padding: EdgeInsets.all(inset),
      child: Align(
        alignment: Alignment.bottomRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: width.isFinite
                ? (width - inset * 2).clamp(0, width)
                : 220,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.bottomRight,
            child: DecoratedBox(
              key: const Key('listing-image-watermark'),
              decoration: BoxDecoration(
                color: const Color(0x73101828),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: const Color(0x59FFFFFF)),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(3, 2, compact ? 5 : 7, 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  textDirection: TextDirection.ltr,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: Image.asset(
                        logoAsset,
                        width: logo,
                        height: logo,
                        fit: BoxFit.cover,
                      ),
                    ),
                    SizedBox(width: compact ? 4 : 6),
                    Text(
                      label,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        inherit: false,
                        fontFamily: AppTheme.englishFont,
                        fontFamilyFallback: const [AppTheme.arabicFont],
                        color: const Color(0xEBFFFFFF),
                        fontSize: font,
                        fontWeight: FontWeight.w600,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints [child] and the listing watermark without copying the image bytes.
class ListingWatermarkedPhoto extends StatelessWidget {
  const ListingWatermarkedPhoto({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: child),
        const ListingImageWatermark(),
      ],
    );
  }
}
