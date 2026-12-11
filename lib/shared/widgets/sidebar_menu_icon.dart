import 'package:flutter/material.dart';

/// Colorful rounded-tile sidebar icons shared by the app menu and web drawer.
class SidebarMenuIcon extends StatelessWidget {
  const SidebarMenuIcon(this.assetName, {super.key, this.size = 40});

  /// File stem under `assets/icons/sidebar/`, e.g. `about`.
  final String assetName;
  final double size;

  /// Shared logical corner radius for every sidebar icon tile.
  static const double cornerRadius = 13;

  static const String _base = 'assets/icons/sidebar';

  static String assetPath(String name) => '$_base/$name.png';

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(cornerRadius),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        assetPath(assetName),
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) {
          return SizedBox(width: size, height: size);
        },
      ),
    );
  }
}
