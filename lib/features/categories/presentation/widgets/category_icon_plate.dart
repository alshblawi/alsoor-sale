import 'package:flutter/material.dart';

import '../category_icon_scales.dart';
import '../category_photos.dart';

/// Rounded-tile artwork shared by category grids and small category marks.
///
/// The product keeps its proportions. [categoryIconContentScale] only removes
/// extra empty margin so every icon sits at the same size, centered, on the
/// page. The container itself stays transparent.
class CategoryIconPlate extends StatelessWidget {
  const CategoryIconPlate({
    super.key,
    required this.asset,
    required this.brightness,
    this.remoteUrl,
    this.size,
  });

  final String asset;
  final Brightness brightness;
  final String? remoteUrl;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final other = asset == categoryOtherIconAsset;
    return ColoredBox(
      key: const Key('category-photo-plate'),
      color: categoryPhotoPlate(brightness),
      child: Padding(
        padding: other ? const EdgeInsets.all(10) : EdgeInsets.zero,
        child: remoteUrl == null
            ? _artwork(asset)
            : Image.network(
                remoteUrl!,
                width: size,
                height: size,
                fit: BoxFit.contain,
                alignment: Alignment.center,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => _artwork(asset),
              ),
      ),
    );
  }

  Widget _artwork(String name) {
    final image = Image.asset(
      name,
      width: size,
      height: size,
      fit: BoxFit.contain,
      alignment: Alignment.center,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => Image.asset(
        categoryFallbackAsset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        alignment: Alignment.center,
        errorBuilder: (_, _, _) => SizedBox.square(
          dimension: size ?? 48,
          child: const ColoredBox(color: Color(0xFFE7E2DA)),
        ),
      ),
    );
    final scaled = ClipRect(
      child: Transform.scale(
        scale: categoryIconContentScale(name),
        alignment: Alignment.center,
        filterQuality: FilterQuality.medium,
        child: image,
      ),
    );
    return scaled;
  }
}
