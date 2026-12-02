import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'listing_input.dart';
import 'listing_models.dart';

/// A photo ready to upload, or the reason it cannot be used.
class PreparedListingImage {
  const PreparedListingImage.ready(this.image) : issue = null;

  const PreparedListingImage.rejected(this.issue) : image = null;

  final ListingImage? image;
  final ListingFieldIssue? issue;
}

/// Keeps JPEG, PNG, WebP, and HEIC bytes. Other images the engine can decode
/// are written as PNG so the existing listing bucket can store them.
///
/// The filename is ignored when the bytes identify the file. An empty file
/// and a file that cannot be decoded are rejected. Files over 8 MiB stay
/// rejected, including after conversion.
Future<PreparedListingImage> prepareListingImage(
  List<int> bytes, {
  required String name,
  String? reported,
}) async {
  // [name] and [reported] stay in the signature so callers pass the picker
  // metadata, but neither one can accept or reject the file.
  if (bytes.isEmpty) {
    return const PreparedListingImage.rejected(ListingFieldIssue.imageRequired);
  }
  final detected = mimeTypeForBytes(bytes);
  if (detected != null && ListingImage.allowedMimeTypes.contains(detected)) {
    final issue = ListingInput.imageIssue(
      byteLength: bytes.length,
      mimeType: detected,
    );
    if (issue != null) return PreparedListingImage.rejected(issue);
    return PreparedListingImage.ready(
      ListingImage(bytes: Uint8List.fromList(bytes), mimeType: detected),
    );
  }
  try {
    final png = await _pngBytes(bytes);
    if (png == null) {
      return const PreparedListingImage.rejected(ListingFieldIssue.imageType);
    }
    final issue = ListingInput.imageIssue(
      byteLength: png.length,
      mimeType: 'image/png',
    );
    if (issue != null) return PreparedListingImage.rejected(issue);
    return PreparedListingImage.ready(
      ListingImage(bytes: png, mimeType: 'image/png'),
    );
  } catch (_) {
    return const PreparedListingImage.rejected(ListingFieldIssue.imageType);
  }
}

/// Normalized rectangle over a vehicle photo. Values are fractions of the image.
///
/// The default is a wide plate-shaped band, small enough to leave the vehicle
/// visible. Pinching keeps [width] and [height] in the same ratio.
class PlateRegion {
  const PlateRegion({
    this.left = (1 - defaultWidth) / 2,
    this.top = 0.66,
    this.width = defaultWidth,
    this.height = defaultHeight,
  });

  static const double defaultWidth = 0.38;
  static const double defaultHeight = 0.16;
  static const double minWidth = 0.16;
  static const double maxWidth = 0.62;
  static const double minHeight = 0.07;
  static const double maxHeight = 0.28;

  final double left;
  final double top;
  final double width;
  final double height;

  /// Scales and moves this region from the gesture's starting point.
  ///
  /// [scale] is relative to this region, not to the last frame. [focusX] and
  /// [focusY] are the image fractions under the fingers when the gesture
  /// began. [panX] and [panY] are how far that point has moved, in image
  /// fractions. [anchorU] and [anchorV] are where that point sits inside the
  /// region, from 0 to 1.
  PlateRegion transformed({
    required double scale,
    required double focusX,
    required double focusY,
    required double panX,
    required double panY,
    required double anchorU,
    required double anchorV,
  }) {
    final safeWidth = width <= 0 ? defaultWidth : width;
    final safeHeight = height <= 0 ? defaultHeight : height;
    final minScale = math.max(minWidth / safeWidth, minHeight / safeHeight);
    final maxScale = math.min(maxWidth / safeWidth, maxHeight / safeHeight);
    final lower = math.min(minScale, maxScale);
    final upper = math.max(minScale, maxScale);
    final requested = scale.isFinite && scale > 0 ? scale : 1.0;
    final limited = requested.clamp(lower, upper).toDouble();
    final nextWidth = safeWidth * limited;
    final nextHeight = safeHeight * limited;
    return PlateRegion(
      left: focusX + panX - anchorU * nextWidth,
      top: focusY + panY - anchorV * nextHeight,
      width: nextWidth,
      height: nextHeight,
    ).clamped();
  }

  /// Keeps the rectangle inside the image without changing its proportions.
  PlateRegion clamped() {
    final width = this.width.clamp(0.04, 1.0).toDouble();
    final height = this.height.clamp(0.04, 1.0).toDouble();
    final left = this.left.clamp(0.0, math.max(0.0, 1 - width)).toDouble();
    final top = this.top.clamp(0.0, math.max(0.0, 1 - height)).toDouble();
    return PlateRegion(left: left, top: top, width: width, height: height);
  }
}

/// Paints the ALSOOR mark over [region] and returns only the new bytes.
///
/// The mark is an opaque rectangle, so every pixel in the selected area is
/// replaced in the file that is published. [mark] is the official icon. A
/// missing icon still paints the navy plate and the ALSOOR name. The source
/// bytes are never returned. The result is rejected when any sampled pixel in
/// the region still shows the source image.
Future<PreparedListingImage> coverLicensePlate(
  ListingImage source, {
  PlateRegion region = const PlateRegion(),
  Uint8List? mark,
}) async {
  final clamped = region.clamped();
  final covered = await _coveredPng(source.bytes, clamped, mark: mark);
  if (covered == null) {
    return const PreparedListingImage.rejected(ListingFieldIssue.imageType);
  }
  final concealed = await coverConceals(source.bytes, covered, clamped);
  if (!concealed) {
    return const PreparedListingImage.rejected(ListingFieldIssue.imageType);
  }
  final issue = ListingInput.imageIssue(
    byteLength: covered.length,
    mimeType: 'image/png',
  );
  if (issue != null) return PreparedListingImage.rejected(issue);
  return PreparedListingImage.ready(
    ListingImage(bytes: covered, mimeType: 'image/png'),
  );
}

/// True when [covered] no longer shows [source] anywhere inside [region].
///
/// Fractions are used, so the same region still lines up after the published
/// file is compressed or resized. Navy paint counts as covered. A pixel that
/// still matches the source, or is transparent, does not.
Future<bool> coverConceals(
  Uint8List source,
  Uint8List covered,
  PlateRegion region,
) async {
  final sourceImage = await _decodeImage(source);
  final coveredImage = await _decodeImage(covered);
  if (sourceImage == null || coveredImage == null) {
    sourceImage?.dispose();
    coveredImage?.dispose();
    return false;
  }
  try {
    final sourceRaw = await sourceImage.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    final coveredRaw = await coveredImage.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    if (sourceRaw == null || coveredRaw == null) return false;
    final sourcePx = sourceRaw.buffer.asUint8List();
    final coveredPx = coveredRaw.buffer.asUint8List();
    const samples = 5;
    for (var y = 0; y < samples; y++) {
      for (var x = 0; x < samples; x++) {
        final u = 0.12 + 0.76 * ((x + 0.5) / samples);
        final v = 0.12 + 0.76 * ((y + 0.5) / samples);
        if (!_pixelConcealed(
          sourcePx: sourcePx,
          sourceWidth: sourceImage.width,
          sourceHeight: sourceImage.height,
          coveredPx: coveredPx,
          coveredWidth: coveredImage.width,
          coveredHeight: coveredImage.height,
          x: region.left + region.width * u,
          y: region.top + region.height * v,
        )) {
          return false;
        }
      }
    }
    return true;
  } finally {
    sourceImage.dispose();
    coveredImage.dispose();
  }
}

Future<ui.Image?> _decodeImage(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      final frame = await codec.getNextFrame();
      return frame.image;
    } finally {
      codec.dispose();
    }
  } catch (_) {
    return null;
  }
}

bool _pixelConcealed({
  required Uint8List sourcePx,
  required int sourceWidth,
  required int sourceHeight,
  required Uint8List coveredPx,
  required int coveredWidth,
  required int coveredHeight,
  required double x,
  required double y,
}) {
  if (sourceWidth <= 0 || sourceHeight <= 0) return false;
  if (coveredWidth <= 0 || coveredHeight <= 0) return false;
  final sx = (x * sourceWidth).floor().clamp(0, sourceWidth - 1);
  final sy = (y * sourceHeight).floor().clamp(0, sourceHeight - 1);
  final cx = (x * coveredWidth).floor().clamp(0, coveredWidth - 1);
  final cy = (y * coveredHeight).floor().clamp(0, coveredHeight - 1);
  final sourceOffset = (sy * sourceWidth + sx) * 4;
  final coveredOffset = (cy * coveredWidth + cx) * 4;
  if (coveredPx[coveredOffset + 3] < 250) return false;
  final red = coveredPx[coveredOffset];
  final green = coveredPx[coveredOffset + 1];
  final blue = coveredPx[coveredOffset + 2];
  if (red == 0x1F && green == 0x39 && blue == 0x69) return true;
  return red != sourcePx[sourceOffset] ||
      green != sourcePx[sourceOffset + 1] ||
      blue != sourcePx[sourceOffset + 2];
}

Future<Uint8List?> _coveredPng(
  List<int> bytes,
  PlateRegion region, {
  Uint8List? mark,
}) async {
  Uint8List? last;
  for (final width in const [null, 2048, 1600, 1280, 960]) {
    final png = await _paintCover(
      bytes,
      region,
      targetWidth: width,
      mark: mark,
    );
    if (png == null) return last;
    last = png;
    if (png.length <= ListingImage.maxBytes) return png;
  }
  return last;
}

Future<Uint8List?> _paintCover(
  List<int> bytes,
  PlateRegion region, {
  required int? targetWidth,
  Uint8List? mark,
}) async {
  final codec = await ui.instantiateImageCodec(
    Uint8List.fromList(bytes),
    targetWidth: targetWidth,
  );
  ui.Image? logo;
  if (mark != null && mark.isNotEmpty) {
    try {
      final logoCodec = await ui.instantiateImageCodec(mark);
      final logoFrame = await logoCodec.getNextFrame();
      logo = logoFrame.image;
      logoCodec.dispose();
    } catch (_) {
      logo = null;
    }
  }
  try {
    final frame = await codec.getNextFrame();
    final image = frame.image;
    try {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawImage(image, ui.Offset.zero, ui.Paint());
      final rect = ui.Rect.fromLTWH(
        region.left * image.width,
        region.top * image.height,
        region.width * image.width,
        region.height * image.height,
      );
      _paintAlsoorCover(canvas, rect, logo);
      final picture = recorder.endRecording();
      final painted = await picture.toImage(image.width, image.height);
      picture.dispose();
      try {
        final data = await painted.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) return null;
        return data.buffer.asUint8List();
      } finally {
        painted.dispose();
      }
    } finally {
      image.dispose();
    }
  } finally {
    logo?.dispose();
    codec.dispose();
  }
}

const _coverNavy = ui.Color(0xFF000000);

void _paintAlsoorCover(ui.Canvas canvas, ui.Rect rect, ui.Image? logo) {
  canvas.save();
  canvas.clipRect(rect);
  canvas.drawRect(rect, ui.Paint()..color = _coverNavy);
  if (logo != null) {
    final side = math.min(rect.width * 0.42, rect.height * 0.55);
    final destination = ui.Rect.fromCenter(
      center: ui.Offset(rect.center.dx, rect.top + rect.height * 0.36),
      width: side,
      height: side,
    );
    canvas.drawImageRect(
      logo,
      ui.Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()),
      destination,
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
  }
  final font = math.min(rect.width * 0.12, rect.height * 0.34).clamp(1.0, 64.0);
  final builder =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            textAlign: ui.TextAlign.center,
            fontSize: font,
            fontWeight: ui.FontWeight.w700,
            maxLines: 1,
          ),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFFFFFFF)))
        ..addText('ALSOOR | السور');
  final paragraph = builder.build()
    ..layout(ui.ParagraphConstraints(width: rect.width * 0.9));
  canvas.drawParagraph(
    paragraph,
    ui.Offset(
      rect.left + rect.width * 0.05,
      rect.bottom - paragraph.height - math.min(4, rect.height * 0.08),
    ),
  );
  canvas.restore();
}

Future<Uint8List?> _pngBytes(List<int> bytes) async {
  final source = Uint8List.fromList(bytes);
  final codec = await ui.instantiateImageCodec(
    source,
    targetWidth: source.length > 1500000 ? 2048 : null,
  );
  try {
    final frame = await codec.getNextFrame();
    final image = frame.image;
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return null;
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}
