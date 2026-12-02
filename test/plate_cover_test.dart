import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/listings/domain/listing_media.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'an opaque cover hides the plate and leaves the surrounding pixels',
    () async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, 80, 40),
        ui.Paint()..color = const ui.Color(0xFFFF0000),
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(80, 40);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      picture.dispose();

      final source = ListingImage(
        bytes: data!.buffer.asUint8List(),
        mimeType: 'image/png',
      );
      final covered = await coverLicensePlate(
        source,
        region: const PlateRegion(
          left: 0.25,
          top: 0.25,
          width: 0.5,
          height: 0.5,
        ),
      );

      final published = covered.image;
      expect(published, isNotNull);
      expect(published!.mimeType, 'image/png');
      expect(published.bytes, isNot(equals(source.bytes)));

      final codec = await ui.instantiateImageCodec(published.bytes);
      final frame = await codec.getNextFrame();
      final raw = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      final width = frame.image.width;
      final height = frame.image.height;
      final pixels = raw!.buffer.asUint8List();
      int pixel(int x, int y) {
        final offset = (y * width + x) * 4;
        return (pixels[offset] << 16) |
            (pixels[offset + 1] << 8) |
            pixels[offset + 2];
      }

      expect(pixel(1, 1), 0xFF0000);
      expect(pixel(width - 2, height - 2), 0xFF0000);
      expect(pixel(22, 12), 0x1F3969);
      expect(pixel(20, 10), 0x1F3969);
      expect(pixel(59, 29), 0x1F3969);
      expect(pixel(19, 10), 0xFF0000);
      expect(
        await coverConceals(
          source.bytes,
          published.bytes,
          const PlateRegion(left: 0.25, top: 0.25, width: 0.5, height: 0.5),
        ),
        isTrue,
      );
      frame.image.dispose();
      codec.dispose();
    },
  );

  test('the default cover is a small plate-shaped band', () {
    const region = PlateRegion();
    expect(region.width, PlateRegion.defaultWidth);
    expect(region.height, PlateRegion.defaultHeight);
    expect(region.width, lessThan(0.5));
    expect(region.height, lessThan(0.25));
    expect(region.width / region.height, closeTo(0.38 / 0.16, 0.001));
    expect(region.left, greaterThanOrEqualTo(0));
    expect(region.top, greaterThanOrEqualTo(0));
    expect(region.left + region.width, lessThanOrEqualTo(1));
    expect(region.top + region.height, lessThanOrEqualTo(1));
  });

  test('one finger moves the cover without resizing or jumping', () {
    const start = PlateRegion();
    final focusX = start.left + start.width / 2;
    final focusY = start.top + start.height / 2;
    final once = start.transformed(
      scale: 1,
      focusX: focusX,
      focusY: focusY,
      panX: 0.1,
      panY: -0.05,
      anchorU: 0.5,
      anchorV: 0.5,
    );
    final twice = start.transformed(
      scale: 1,
      focusX: focusX,
      focusY: focusY,
      panX: 0.1,
      panY: -0.05,
      anchorU: 0.5,
      anchorV: 0.5,
    );
    expect(once.width, closeTo(start.width, 0.0001));
    expect(once.height, closeTo(start.height, 0.0001));
    expect(once.left, closeTo(start.left + 0.1, 0.0001));
    expect(once.top, closeTo(start.top - 0.05, 0.0001));
    expect(twice.left, closeTo(once.left, 0.0001));
    expect(twice.width, closeTo(once.width, 0.0001));
  });

  test('two fingers scale around the pinch and keep the plate shape', () {
    const start = PlateRegion();
    final focusX = start.left + start.width / 2;
    final focusY = start.top + start.height / 2;
    final scaled = start.transformed(
      scale: 1.2,
      focusX: focusX,
      focusY: focusY,
      panX: 0,
      panY: 0,
      anchorU: 0.5,
      anchorV: 0.5,
    );
    final again = start.transformed(
      scale: 1.2,
      focusX: focusX,
      focusY: focusY,
      panX: 0,
      panY: 0,
      anchorU: 0.5,
      anchorV: 0.5,
    );
    expect(scaled.width, closeTo(start.width * 1.2, 0.0001));
    expect(scaled.height, closeTo(start.height * 1.2, 0.0001));
    expect(
      scaled.width / scaled.height,
      closeTo(start.width / start.height, 0.0001),
    );
    expect(scaled.left + scaled.width / 2, closeTo(focusX, 0.0001));
    expect(scaled.top + scaled.height / 2, closeTo(focusY, 0.0001));
    expect(again.width, closeTo(scaled.width, 0.0001));
  });

  test('scale stops at the minimum and maximum and stays inside the image', () {
    const start = PlateRegion();
    final focusX = start.left + start.width / 2;
    final focusY = start.top + start.height / 2;
    final tiny = start.transformed(
      scale: 0.01,
      focusX: focusX,
      focusY: focusY,
      panX: 0,
      panY: 0,
      anchorU: 0.5,
      anchorV: 0.5,
    );
    final huge = start.transformed(
      scale: 8,
      focusX: focusX,
      focusY: focusY,
      panX: 0,
      panY: 0,
      anchorU: 0.5,
      anchorV: 0.5,
    );
    final shoved = start.transformed(
      scale: 1,
      focusX: focusX,
      focusY: focusY,
      panX: -3,
      panY: 3,
      anchorU: 0.5,
      anchorV: 0.5,
    );
    expect(tiny.width, greaterThanOrEqualTo(PlateRegion.minWidth - 0.001));
    expect(tiny.height, greaterThanOrEqualTo(PlateRegion.minHeight - 0.001));
    expect(tiny.width, lessThan(start.width));
    expect(huge.width, lessThanOrEqualTo(PlateRegion.maxWidth + 0.001));
    expect(huge.height, lessThanOrEqualTo(PlateRegion.maxHeight + 0.001));
    expect(huge.width, greaterThan(start.width));
    for (final region in [tiny, huge, shoved]) {
      expect(
        region.width / region.height,
        closeTo(start.width / start.height, 0.02),
      );
      expect(region.left, greaterThanOrEqualTo(0));
      expect(region.top, greaterThanOrEqualTo(0));
      expect(region.left + region.width, lessThanOrEqualTo(1.001));
      expect(region.top + region.height, lessThanOrEqualTo(1.001));
    }
  });

  test('the same fractions cover a wide photo and a tall photo', () async {
    const region = PlateRegion(left: 0.2, top: 0.4, width: 0.4, height: 0.2);
    for (final size in const [(160, 40), (40, 160)]) {
      final source = ListingImage(
        bytes: await _solidPng(size.$1, size.$2),
        mimeType: 'image/png',
      );
      final covered = await coverLicensePlate(source, region: region);
      final published = covered.image;
      expect(published, isNotNull);
      expect(
        await coverConceals(source.bytes, published!.bytes, region),
        isTrue,
      );
      final codec = await ui.instantiateImageCodec(published.bytes);
      final frame = await codec.getNextFrame();
      final raw = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      final pixels = raw!.buffer.asUint8List();
      int pixel(int x, int y) {
        final offset = (y * frame.image.width + x) * 4;
        return (pixels[offset] << 16) |
            (pixels[offset + 1] << 8) |
            pixels[offset + 2];
      }

      final x = ((region.left + region.width / 2) * frame.image.width).floor();
      final y = ((region.top + region.height * 0.15) * frame.image.height)
          .floor();
      expect(pixel(x, y), 0x1F3969);
      expect(pixel(1, 1), 0xFF0000);
      frame.image.dispose();
      codec.dispose();
    }
  });

  test('an uncovered copy of the photo does not count as hidden', () async {
    final bytes = await _solidPng(80, 40);
    expect(await coverConceals(bytes, bytes, const PlateRegion()), isFalse);
  });

  test('a file that cannot be covered is rejected instead of published', () {
    final source = ListingImage(
      bytes: Uint8List.fromList(const [1, 2, 3, 4]),
      mimeType: 'image/png',
    );
    expect(coverLicensePlate(source), throwsA(isA<Object>()));
  });
}

Future<Uint8List> _solidPng(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()..color = const ui.Color(0xFFFF0000),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}
