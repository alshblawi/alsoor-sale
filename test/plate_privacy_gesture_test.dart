import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/listings/domain/listing_media.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/features/listings/presentation/plate_privacy_sheet.dart';
import 'package:go_router/go_router.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';

const _owner = UserProfile(
  id: 'user-1',
  displayName: 'Ada Lovelace',
  username: 'ada',
  preferredLanguage: 'en',
  status: 'active',
  suspendedUntil: null,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('contain framing follows wide and tall photos', () {
    final wide = platePreviewFrame(const Size(200, 100), 4);
    expect(wide.width, closeTo(200, 0.1));
    expect(wide.height, closeTo(50, 0.1));
    expect(wide.top, closeTo(25, 0.1));

    final tall = platePreviewFrame(const Size(100, 200), 0.5);
    expect(tall.height, closeTo(200, 0.1));
    expect(tall.width, closeTo(100, 0.1));
    expect(tall.left, closeTo(0, 0.1));

    final matched = platePreviewFrame(const Size(200, 100), 2);
    expect(matched, const Rect.fromLTWH(0, 0, 200, 100));
  });

  testWidgets('one finger drags the cover and leaves the photo still', (
    tester,
  ) async {
    await _openSheet(tester, await _png(tester, 80, 40));
    expect(find.byType(Slider), findsNothing);
    expect(find.byKey(const Key('plate-privacy-show')), findsOneWidget);
    expect(find.byKey(const Key('plate-privacy-hide')), findsOneWidget);

    final image = tester.getRect(find.byKey(const Key('plate-privacy-image')));
    final before = tester.getRect(
      find.byKey(const Key('plate-privacy-handle')),
    );
    final preview = tester.getRect(
      find.byKey(const Key('plate-privacy-preview')),
    );
    final gesture = await tester.startGesture(before.center);
    await tester.pump();
    await gesture.moveBy(const Offset(24, 0));
    await tester.pump();
    final mid = tester.getRect(find.byKey(const Key('plate-privacy-handle')));
    await gesture.moveBy(const Offset(24, -20));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    final after = tester.getRect(find.byKey(const Key('plate-privacy-handle')));
    final imageAfter = tester.getRect(
      find.byKey(const Key('plate-privacy-image')),
    );

    expect(mid.left - before.left, closeTo(24, 3));
    expect(after.left - mid.left, closeTo(24, 3));
    expect(after.top, lessThan(mid.top - 12));
    expect(after.width, closeTo(before.width, 1.5));
    expect(after.height, closeTo(before.height, 1.5));
    expect(
      after.width / after.height,
      closeTo(before.width / before.height, 0.05),
    );
    expect(imageAfter, image);
    expect(after.left, greaterThanOrEqualTo(preview.left - 1));
    expect(after.top, greaterThanOrEqualTo(preview.top - 1));
    expect(after.right, lessThanOrEqualTo(preview.right + 1));
    expect(after.bottom, lessThanOrEqualTo(preview.bottom + 1));
  });

  testWidgets('a drag that starts on the photo does not move the cover', (
    tester,
  ) async {
    await _openSheet(tester, await _png(tester, 80, 40));
    final preview = tester.getRect(
      find.byKey(const Key('plate-privacy-preview')),
    );
    final before = tester.getRect(
      find.byKey(const Key('plate-privacy-handle')),
    );
    final gesture = await tester.startGesture(
      preview.topCenter + const Offset(0, 8),
    );
    await gesture.moveBy(const Offset(40, 30));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    final after = tester.getRect(find.byKey(const Key('plate-privacy-handle')));
    final previewAfter = tester.getRect(
      find.byKey(const Key('plate-privacy-preview')),
    );
    expect(
      after.left - previewAfter.left,
      closeTo(before.left - preview.left, 1),
    );
    expect(after.top - previewAfter.top, closeTo(before.top - preview.top, 1));
  });

  testWidgets('two fingers enlarge the cover without stretching it', (
    tester,
  ) async {
    await _openSheet(tester, await _png(tester, 80, 40));
    final preview = tester.getRect(
      find.byKey(const Key('plate-privacy-preview')),
    );
    final before = tester.getRect(
      find.byKey(const Key('plate-privacy-handle')),
    );
    final first = await tester.startGesture(
      before.center - const Offset(18, 0),
    );
    final second = await tester.startGesture(
      before.center + const Offset(18, 0),
    );
    await tester.pump();
    await first.moveBy(const Offset(-36, 0));
    await second.moveBy(const Offset(36, 0));
    await tester.pump();
    await first.up();
    await second.up();
    await tester.pump();
    final after = tester.getRect(find.byKey(const Key('plate-privacy-handle')));

    expect(after.width, greaterThan(before.width + 24));
    expect(
      after.width,
      lessThanOrEqualTo(preview.width * PlateRegion.maxWidth + 2),
    );
    expect(
      (after.width / preview.width) / (after.height / preview.height),
      closeTo(PlateRegion.defaultWidth / PlateRegion.defaultHeight, 0.08),
    );
    expect(after.left, greaterThanOrEqualTo(preview.left - 1));
    expect(after.right, lessThanOrEqualTo(preview.right + 1));
  });

  testWidgets('a hard pinch stops at the minimum and maximum sizes', (
    tester,
  ) async {
    await _openSheet(tester, await _png(tester, 80, 40));
    final preview = tester.getRect(
      find.byKey(const Key('plate-privacy-preview')),
    );
    final before = tester.getRect(
      find.byKey(const Key('plate-privacy-handle')),
    );
    await _pinch(tester, before, spread: -14);
    final small = tester.getRect(find.byKey(const Key('plate-privacy-handle')));
    expect(small.width, lessThan(before.width * 0.7));
    expect(small.width / preview.width, closeTo(PlateRegion.minWidth, 0.04));
    expect(small.left, greaterThanOrEqualTo(preview.left - 1));
    expect(small.bottom, lessThanOrEqualTo(preview.bottom + 1));

    await _pinch(tester, small, spread: 80);
    final large = tester.getRect(find.byKey(const Key('plate-privacy-handle')));
    expect(large.width / preview.width, closeTo(PlateRegion.maxWidth, 0.04));
    expect(large.left, greaterThanOrEqualTo(preview.left - 1));
    expect(large.right, lessThanOrEqualTo(preview.right + 1));
    expect(large.top, greaterThanOrEqualTo(preview.top - 1));
    expect(large.bottom, lessThanOrEqualTo(preview.bottom + 1));
  });

  testWidgets('the cover cannot be dragged outside the photo', (tester) async {
    await _openSheet(tester, await _png(tester, 120, 40));
    final preview = tester.getRect(
      find.byKey(const Key('plate-privacy-preview')),
    );
    await tester.drag(
      find.byKey(const Key('plate-privacy-handle')),
      const Offset(-900, -900),
    );
    await tester.pump();
    final after = tester.getRect(find.byKey(const Key('plate-privacy-handle')));
    expect(after.left, greaterThanOrEqualTo(preview.left - 1));
    expect(after.top, greaterThanOrEqualTo(preview.top - 1));
    expect(after.right, lessThanOrEqualTo(preview.right + 1));
    expect(after.bottom, lessThanOrEqualTo(preview.bottom + 1));
    expect(after.width, greaterThan(10));
  });

  testWidgets('a tall photo keeps the cover inside its frame', (tester) async {
    await _openSheet(tester, await _png(tester, 40, 120));
    final preview = tester.getRect(
      find.byKey(const Key('plate-privacy-preview')),
    );
    final handle = tester.getRect(
      find.byKey(const Key('plate-privacy-handle')),
    );
    final frame = platePreviewFrame(
      preview.size,
      40 / 120,
    ).shift(preview.topLeft);
    expect(frame.height, greaterThan(frame.width));
    expect(handle.left, greaterThanOrEqualTo(frame.left - 1));
    expect(handle.right, lessThanOrEqualTo(frame.right + 1));
    expect(handle.top, greaterThanOrEqualTo(frame.top - 1));
    expect(handle.bottom, lessThanOrEqualTo(frame.bottom + 1));
    expect(handle.width / frame.width, closeTo(PlateRegion.defaultWidth, 0.03));
    expect(
      handle.height / frame.height,
      closeTo(PlateRegion.defaultHeight, 0.03),
    );
  });

  testWidgets('the placed cover is baked into the published image', (
    tester,
  ) async {
    PlatePrivacyChoice? choice;
    final source = await _png(tester, 80, 40);
    await _openSheet(tester, source, onChoice: (value) => choice = value);
    final preview = tester.getRect(
      find.byKey(const Key('plate-privacy-preview')),
    );
    await tester.drag(
      find.byKey(const Key('plate-privacy-handle')),
      Offset(0, -preview.height * 0.2),
    );
    await tester.pump();
    final handle = tester.getRect(
      find.byKey(const Key('plate-privacy-handle')),
    );
    final left = (handle.left - preview.left) / preview.width;
    final top = (handle.top - preview.top) / preview.height;
    final width = handle.width / preview.width;
    final height = handle.height / preview.height;

    await tester.tap(find.byKey(const Key('plate-privacy-hide')));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    await tester.pump();
    expect(find.byKey(const Key('plate-privacy-review')), findsOneWidget);
    await tester.tap(find.byKey(const Key('plate-privacy-use')));
    await tester.pumpAndSettle();

    final published = choice?.image;
    expect(choice?.hidden, isTrue);
    expect(published, isNotNull);
    expect(published!.bytes, isNot(equals(source)));
    expect(published.mimeType, 'image/png');
    final region = PlateRegion(
      left: left,
      top: top,
      width: width,
      height: height,
    );
    final colors = await tester.runAsync(() async {
      final concealed = await coverConceals(source, published.bytes, region);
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

      final insideX = ((left + width / 2) * frame.image.width).floor();
      final insideY = ((top + height / 2) * frame.image.height).floor();
      final outsideY =
          ((0.66 + PlateRegion.defaultHeight / 2) * frame.image.height).floor();
      final result = (
        concealed,
        pixel(insideX, insideY),
        pixel(insideX, outsideY),
      );
      frame.image.dispose();
      codec.dispose();
      return result;
    });
    expect(colors?.$1, isTrue);
    expect(colors?.$2, isNot(0xFF0000));
    expect(colors?.$3, 0xFF0000);
  });
}

Future<Uint8List> _png(WidgetTester tester, int width, int height) async {
  final bytes = await tester.runAsync(() => _solidPng(width, height));
  return bytes!;
}

Future<void> _pinch(
  WidgetTester tester,
  Rect mark, {
  required double spread,
}) async {
  final first = await tester.startGesture(mark.center - const Offset(16, 0));
  final second = await tester.startGesture(mark.center + const Offset(16, 0));
  await tester.pump();
  await first.moveBy(Offset(-spread, 0));
  await second.moveBy(Offset(spread, 0));
  await tester.pump();
  await first.up();
  await second.up();
  await tester.pump();
}

Future<void> _openSheet(
  WidgetTester tester,
  Uint8List source, {
  ValueChanged<PlatePrivacyChoice?>? onChoice,
}) async {
  final auth = RestoredSessionRepository(profile: _owner);
  addTearDown(auth.dispose);
  await pumpApp(
    tester,
    authRepository: auth,
    router: GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () async {
                final choice = await showPlatePrivacySheet(
                  context,
                  image: ListingImage(bytes: source, mimeType: 'image/png'),
                );
                onChoice?.call(choice);
              },
              child: const Text('Open plate'),
            ),
          ),
        ),
      ],
    ),
  );
  await tester.tap(find.text('Open plate'));
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('plate-privacy-handle')), findsOneWidget);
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
