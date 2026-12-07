import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';

/// A scannable code for [AppConstants.websiteUrl].
///
/// Dark ALSOOR blue on white, with the original app icon in the quiet center.
class WebsiteQrCard extends StatefulWidget {
  const WebsiteQrCard({super.key});

  @override
  State<WebsiteQrCard> createState() => _WebsiteQrCardState();
}

class _WebsiteQrCardState extends State<WebsiteQrCard> {
  final _boundary = GlobalKey();
  var _busy = false;

  Future<void> _deliver({required bool share}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final png = await _png();
      if (!mounted || png == null) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(png, mimeType: 'image/png', name: 'alsoor-shop.png'),
          ],
          text: share ? AppConstants.websiteUrl : null,
          subject: AppConstants.websiteUrl,
          downloadFallbackEnabled: true,
          fileNameOverrides: const ['alsoor-shop.png'],
        ),
      );
    } catch (_) {
      if (!mounted) return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<Uint8List?> _png() async {
    final boundary =
        _boundary.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes?.buffer.asUint8List();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.palette.surface,
              borderRadius: AppRadii.lgAll,
              border: Border.all(color: context.palette.hairline),
              boxShadow: AppShadows.soft,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RepaintBoundary(
                    key: _boundary,
                    child: ColoredBox(
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            QrImageView(
                              key: const Key('website-qr'),
                              semanticsLabel: AppConstants.websiteUrl,
                              data: AppConstants.websiteUrl,
                              version: QrVersions.auto,
                              size: 240,
                              padding: const EdgeInsets.all(16),
                              backgroundColor: Colors.white,
                              errorCorrectionLevel: QrErrorCorrectLevel.H,
                              eyeStyle: const QrEyeStyle(
                                eyeShape: QrEyeShape.circle,
                                color: Color(0xFF004F9F),
                              ),
                              dataModuleStyle: const QrDataModuleStyle(
                                dataModuleShape: QrDataModuleShape.circle,
                                color: Color(0xFF004F9F),
                              ),
                              embeddedImage: const AssetImage(
                                'assets/icons/alsoor_sale_icon.png',
                              ),
                              embeddedImageStyle: const QrEmbeddedImageStyle(
                                size: Size(46, 46),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              AppConstants.websiteUrl,
                              key: const Key('website-qr-address'),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('website-qr-save'),
                          onPressed: _busy
                              ? null
                              : () => _deliver(share: false),
                          child: Text(l10n.websiteQrSave),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: FilledButton(
                          key: const Key('website-qr-share'),
                          onPressed: _busy ? null : () => _deliver(share: true),
                          child: Text(l10n.websiteQrShare),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
