import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../ads/presentation/listing_watermark.dart';
import '../domain/listing_media.dart';
import '../domain/listing_models.dart';

/// The image that may be uploaded, after the seller chooses plate privacy.
class PlatePrivacyChoice {
  const PlatePrivacyChoice({required this.image, required this.hidden});

  /// Bytes that are safe to put in the public listing bucket.
  final ListingImage image;

  /// True when [image] is the covered copy and the source must not be uploaded.
  final bool hidden;
}

/// Asks the seller to keep or cover the plate, then shows the bytes that
/// would be published before they confirm.
Future<PlatePrivacyChoice?> showPlatePrivacySheet(
  BuildContext context, {
  required ListingImage image,
}) {
  return showDialog<PlatePrivacyChoice>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _PlatePrivacyDialog(image: image),
  );
}

class _PlatePrivacyDialog extends StatefulWidget {
  const _PlatePrivacyDialog({required this.image});

  final ListingImage image;

  @override
  State<_PlatePrivacyDialog> createState() => _PlatePrivacyDialogState();
}

class _PlatePrivacyDialogState extends State<_PlatePrivacyDialog> {
  var _region = const PlateRegion();
  Uint8List? _covered;
  var _busy = false;
  var _hidden = false;
  String? _error;
  double? _aspect;

  @override
  void initState() {
    super.initState();
    Zone.root.run(_readAspect);
  }

  Future<void> _readAspect() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.image.bytes);
      final frame = await codec.getNextFrame();
      final width = frame.image.width;
      final height = frame.image.height;
      frame.image.dispose();
      codec.dispose();
      if (!mounted || width <= 0 || height <= 0) return;
      setState(() => _aspect = width / height);
    } catch (_) {}
  }

  Future<Uint8List?> _logo() async {
    try {
      final data = await rootBundle.load(ListingImageWatermark.logoAsset);
      return data.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _hide() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final PreparedListingImage prepared;
    try {
      final mark = await _logo();
      // The codec must finish on the root zone. A widget test's fake zone
      // never completes it, and the same hop is harmless in the app.
      prepared = await Zone.root.run(
        () => coverLicensePlate(widget.image, region: _region, mark: mark),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _hidden = false;
        _covered = null;
        _error = context.l10n.platePrivacyFailed;
      });
      return;
    }
    if (!mounted) return;
    final covered = prepared.image;
    setState(() {
      _busy = false;
      if (covered == null) {
        _hidden = false;
        _covered = null;
        _error = context.l10n.platePrivacyFailed;
        return;
      }
      _covered = covered.bytes;
      _hidden = true;
    });
  }

  void _show() {
    setState(() {
      _hidden = false;
      _covered = null;
      _error = null;
    });
  }

  void _use() {
    if (_busy || (_error != null && !_hidden)) return;
    if (_hidden) {
      final covered = _covered;
      if (covered == null) return;
      Navigator.of(context).pop(
        PlatePrivacyChoice(
          image: ListingImage(bytes: covered, mimeType: 'image/png'),
          hidden: true,
        ),
      );
      return;
    }
    Navigator.of(
      context,
    ).pop(PlatePrivacyChoice(image: widget.image, hidden: false));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final preview = _hidden ? _covered : null;
    return AlertDialog(
      title: Text(l10n.platePrivacyTitle),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.platePrivacyHint),
            const SizedBox(height: AppSpacing.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: _PlatePreview(
                bytes: preview ?? widget.image.bytes,
                region: _region,
                aspect: _aspect,
                showHandle: !_hidden && !_busy,
                onRegion: (region) => setState(() => _region = region),
              ),
            ),
            if (_hidden) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.platePrivacyReview,
                key: const Key('plate-privacy-review'),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                OutlinedButton(
                  key: const Key('plate-privacy-show'),
                  onPressed: _busy ? null : _show,
                  child: Text(l10n.platePrivacyShow),
                ),
                FilledButton.tonal(
                  key: const Key('plate-privacy-hide'),
                  onPressed: _busy ? null : _hide,
                  child: Text(
                    _busy ? l10n.platePrivacyWorking : l10n.platePrivacyHide,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('plate-privacy-cancel'),
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.authCancel),
        ),
        FilledButton(
          key: const Key('plate-privacy-use'),
          onPressed: _busy || (_error != null && !_hidden) ? null : _use,
          child: Text(l10n.platePrivacyUse),
        ),
      ],
    );
  }
}

/// The displayed photo inside [bounds] when the image uses [BoxFit.contain].
Rect platePreviewFrame(Size bounds, double imageAspect) {
  if (bounds.isEmpty || !imageAspect.isFinite || imageAspect <= 0) {
    return Offset.zero & bounds;
  }
  final fitted = applyBoxFit(
    BoxFit.contain,
    Size(imageAspect * 1000, 1000),
    bounds,
  );
  return Alignment.center.inscribe(fitted.destination, Offset.zero & bounds);
}

class _PlatePreview extends StatefulWidget {
  const _PlatePreview({
    required this.bytes,
    required this.region,
    required this.showHandle,
    required this.onRegion,
    this.aspect,
  });

  final Uint8List bytes;
  final PlateRegion region;
  final bool showHandle;
  final ValueChanged<PlateRegion> onRegion;
  final double? aspect;

  @override
  State<_PlatePreview> createState() => _PlatePreviewState();
}

class _PlatePreviewState extends State<_PlatePreview> {
  final _stackKey = GlobalKey();
  PlateRegion? _origin;
  Offset? _originFocal;
  double _anchorU = 0.5;
  double _anchorV = 0.5;

  double get _imageAspect {
    final aspect = widget.aspect;
    if (aspect == null || !aspect.isFinite || aspect <= 0) return 4 / 3;
    return aspect;
  }

  RenderBox? get _box {
    final box = _stackKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    return box;
  }

  Rect _frame(RenderBox box) => platePreviewFrame(box.size, _imageAspect);

  Rect _markRect(Rect frame) {
    return Rect.fromLTWH(
      frame.left + widget.region.left * frame.width,
      frame.top + widget.region.top * frame.height,
      widget.region.width * frame.width,
      widget.region.height * frame.height,
    );
  }

  void _rememberAnchor(Rect frame, Offset local, PlateRegion region) {
    if (frame.width <= 0 || frame.height <= 0) return;
    final fx = ((local.dx - frame.left) / frame.width).clamp(0.0, 1.0);
    final fy = ((local.dy - frame.top) / frame.height).clamp(0.0, 1.0);
    final width = region.width == 0 ? 1.0 : region.width;
    final height = region.height == 0 ? 1.0 : region.height;
    _anchorU = ((fx - region.left) / width).clamp(0.0, 1.0);
    _anchorV = ((fy - region.top) / height).clamp(0.0, 1.0);
  }

  void _start(ScaleStartDetails details) {
    final box = _box;
    if (box == null) return;
    final local = box.globalToLocal(details.focalPoint);
    _origin = widget.region;
    _originFocal = local;
    _rememberAnchor(_frame(box), local, widget.region);
  }

  void _update(ScaleUpdateDetails details) {
    final box = _box;
    final origin = _origin;
    final start = _originFocal;
    if (box == null || origin == null || start == null) return;
    final frame = _frame(box);
    if (frame.width <= 0 || frame.height <= 0) return;
    final local = box.globalToLocal(details.focalPoint);
    widget.onRegion(
      origin.transformed(
        scale: details.pointerCount >= 2 ? details.scale : 1,
        focusX: (start.dx - frame.left) / frame.width,
        focusY: (start.dy - frame.top) / frame.height,
        panX: (local.dx - start.dx) / frame.width,
        panY: (local.dy - start.dy) / frame.height,
        anchorU: _anchorU,
        anchorV: _anchorV,
      ),
    );
  }

  void _end(ScaleEndDetails details) {
    if (details.pointerCount > 0) return;
    _origin = null;
    _originFocal = null;
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      key: const Key('plate-privacy-preview'),
      borderRadius: AppRadii.mdAll,
      child: AspectRatio(
        aspectRatio: _imageAspect,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final frame = platePreviewFrame(
              Size(constraints.maxWidth, constraints.maxHeight),
              _imageAspect,
            );
            final rect = _markRect(frame);
            return Stack(
              key: _stackKey,
              fit: StackFit.expand,
              children: [
                IgnorePointer(
                  child: Image.memory(
                    widget.bytes,
                    key: const Key('plate-privacy-image'),
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                  ),
                ),
                if (widget.showHandle)
                  Positioned.fromRect(
                    rect: rect,
                    child: GestureDetector(
                      key: const Key('plate-privacy-handle'),
                      behavior: HitTestBehavior.opaque,
                      onScaleStart: _start,
                      onScaleUpdate: _update,
                      onScaleEnd: _end,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(0xFF000000),
                          border: Border.fromBorderSide(
                            BorderSide(color: Colors.white, width: 2),
                          ),
                        ),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: Text(
                                'السور | ALSOOR',
                                key: Key('plate-privacy-mark'),
                                maxLines: 1,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
