import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Corner mark drawn over a listing photo. It does not change the file.
class ListingImageWatermark extends StatelessWidget {
  const ListingImageWatermark({super.key});

  static const label = 'ALSOOR SALE';
  static const logoAsset = 'assets/icons/alsoor_sale_icon.png';

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: IgnorePointer(child: LayoutBuilder(builder: _mark)),
    );
  }

  static Widget _mark(BuildContext context, BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final compact = !width.isFinite || width < 280;
    final logo = compact ? 14.0 : 18.0;
    final font = compact ? 9.5 : 11.5;
    final inset = compact ? 6.0 : 10.0;
    return Directionality(
      // Keep the mark on the visual bottom-right in RTL and LTR.
      textDirection: TextDirection.ltr,
      child: Padding(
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
                decoration: const BoxDecoration(
                  // No plate or border — only a soft drop shadow under the mark.
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x66000000),
                      blurRadius: 8,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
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
                    SizedBox(width: compact ? 4 : 5),
                    Text(
                      label,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        inherit: false,
                        fontFamily: AppTheme.englishFont,
                        color: const Color(0xF2FFFFFF),
                        fontSize: font,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                        height: 1.1,
                        shadows: const [
                          Shadow(
                            color: Color(0x99000000),
                            blurRadius: 6,
                            offset: Offset(0, 1),
                          ),
                        ],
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
