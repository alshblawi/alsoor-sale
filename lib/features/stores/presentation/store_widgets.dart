import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../domain/store_models.dart';
import '../domain/store_money.dart';
import '../domain/store_pricing.dart';
import '../domain/store_website.dart';

const storeThemeChoices = [
  '#000000',
  '#1D1D1F',
  '#0C7C6E',
  '#C21F32',
  '#7A3FE0',
  '#8A5604',
  '#1A62A8',
  '#B42368',
];

Color storeColor(String hex) {
  final match = RegExp(r'^#([0-9A-Fa-f]{6})$').firstMatch(hex.trim());
  if (match == null) return const Color(0xFF000000);
  return Color(0xFF000000 | int.parse(match.group(1)!, radix: 16));
}

String storeFailureText(AppLocalizations l10n, Object error) {
  final code = error is StoreFailure ? error.code : '';
  return switch (code) {
    'rate_limit_exceeded' => l10n.storeRateLimited,
    'cannot_order_own_store' => l10n.storeOwnOrder,
    'insufficient_stock' => l10n.storeInsufficient,
    'invalid_store_website' => l10n.storeWebsiteInvalid,
    'store_logo' ||
    'store_logo_path' ||
    'storage_object_missing' => l10n.storeLogoInvalid,
    'store_name' => l10n.storeNameInvalid,
    'unavailable' => l10n.storeFailure,
    _ =>
      error is StoreFailure && (error.message?.trim().isNotEmpty ?? false)
          ? error.message!.trim()
          : l10n.storeFailure,
  };
}

String storeStatusText(AppLocalizations l10n, String status) {
  return switch (status) {
    'confirmed' => l10n.storeConfirmed,
    'cancelled' => l10n.storeCancelled,
    'completed' => l10n.storeCompleted,
    'pending' => l10n.storePending,
    _ => status,
  };
}

class StoreMark extends StatelessWidget {
  const StoreMark({
    super.key,
    required this.name,
    required this.color,
    this.size = 56,
  });

  final String name;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final letter = trimmed.isEmpty
        ? 'A'
        : String.fromCharCode(trimmed.runes.first);
    final onColor = color.computeLuminance() > 0.6
        ? const Color(0xFF1D1D1F)
        : Colors.white;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: context.palette.hairline),
      ),
      child: Text(
        letter,
        style: TextStyle(
          color: onColor,
          fontSize: size * 0.38,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Tells open store directories to load again after an administrator deletes one.
class StoreDirectoryRefresh {
  StoreDirectoryRefresh._();

  static final tick = ValueNotifier<int>(0);

  static void bump() => tick.value++;
}

/// Fills a store frame edge to edge. A different source shape is cropped
/// from the center. The widget does not add a plate behind the pixels.
class StoreFrameImage extends StatelessWidget {
  const StoreFrameImage({
    super.key,
    required this.image,
    required this.fallback,
  });

  final ImageProvider? image;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final provider = image;
    if (provider == null) return fallback;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cacheWidth = width.isFinite && width > 0
            ? (width * MediaQuery.devicePixelRatioOf(context)).round()
            : null;
        return SizedBox.expand(
          child: Image(
            image: cacheWidth == null
                ? provider
                : ResizeImage(provider, width: cacheWidth),
            fit: BoxFit.cover,
            alignment: Alignment.center,
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => fallback,
          ),
        );
      },
    );
  }
}

/// Square window inside a source image. Scale 1 keeps the largest centered
/// square. A larger scale is an explicit zoom chosen by the administrator.
Rect storeLogoCropRect({
  required int width,
  required int height,
  double scale = 1,
  double alignX = 0.5,
  double alignY = 0.5,
}) {
  final safeScale = scale.clamp(1.0, 3.0);
  final side = math.min(width, height) / safeScale;
  final left = ((width - side) * alignX.clamp(0.0, 1.0)).clamp(
    0.0,
    width - side,
  );
  final top = ((height - side) * alignY.clamp(0.0, 1.0)).clamp(
    0.0,
    height - side,
  );
  return Rect.fromLTWH(left, top, side, side);
}

Future<Uint8List> cropStoreLogoBytes(
  Uint8List bytes, {
  double scale = 1,
  double alignX = 0.5,
  double alignY = 0.5,
}) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final source = storeLogoCropRect(
    width: image.width,
    height: image.height,
    scale: scale,
    alignX: alignX,
    alignY: alignY,
  );
  final side = 960;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawImageRect(
    image,
    source,
    Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()),
    Paint()..filterQuality = FilterQuality.medium,
  );
  final cropped = await recorder.endRecording().toImage(side, side);
  final data = await cropped.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  cropped.dispose();
  return data!.buffer.asUint8List();
}

class StoreBanner extends StatelessWidget {
  const StoreBanner({super.key, required this.color, this.imageUrl});

  final Color color;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim() ?? '';
    return AspectRatio(
      aspectRatio: 3,
      child: ClipRRect(
        borderRadius: AppRadii.lgAll,
        child: url.isEmpty
            ? DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, Color.lerp(color, Colors.black, 0.25)!],
                  ),
                ),
              )
            : Image.network(url, fit: BoxFit.cover),
      ),
    );
  }
}

class StorePriceLabel extends StatelessWidget {
  const StorePriceLabel({
    super.key,
    required this.baseFils,
    required this.currentFils,
  });

  final int baseFils;
  final int currentFils;

  @override
  Widget build(BuildContext context) {
    final discounted = currentFils < baseFils;
    final style = Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);
    return Row(
      children: [
        Text('${filsToKwd(currentFils)} KWD', style: style),
        if (discounted) ...[
          const SizedBox(width: AppSpacing.xs),
          Text(
            filsToKwd(baseFils),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              decoration: TextDecoration.lineThrough,
              color: context.palette.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class StoreEmpty extends StatelessWidget {
  const StoreEmpty({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.bodyLarge?.copyWith(color: context.palette.textSecondary),
      ),
    );
  }
}

List<StoreOfferTerms> offerTerms(List<StoreOffer> offers) {
  return [
    for (final offer in offers)
      if (offer.isCurrent)
        StoreOfferTerms(
          productIds: offer.productIds,
          startsAt: offer.startsAt,
          endsAt: offer.endsAt,
          percentOff: offer.percentOff,
          amountOffFils: offer.amountOffFils,
        ),
  ];
}

Future<Uint8List> cropBannerBytes(
  Uint8List bytes, {
  double alignX = 0.5,
  double alignY = 0.5,
}) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final source = bannerCropRect(
    width: image.width,
    height: image.height,
    alignX: alignX,
    alignY: alignY,
  );
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawImageRect(
    image,
    source,
    const Rect.fromLTWH(0, 0, 1200, 400),
    Paint()..filterQuality = FilterQuality.medium,
  );
  final cropped = await recorder.endRecording().toImage(1200, 400);
  final data = await cropped.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  cropped.dispose();
  return data!.buffer.asUint8List();
}

/// Opens the merchant's saved website. A missing or unsafe address stays in the app.
Future<void> openStoreWebsite(BuildContext context, DigitalStore store) async {
  final l10n = context.l10n;
  final url = publicHttpsUrl(store.websiteUrl ?? '');
  if (url == null) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.storeWebsiteMissing)));
    return;
  }
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    opened = false;
  }
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.storeWebsiteInvalid)));
  }
}
