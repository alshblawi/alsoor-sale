import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/stores/presentation/store_widgets.dart';

void main() {
  test('a square logo keeps its full frame at scale 1', () {
    final rect = storeLogoCropRect(width: 100, height: 100);
    expect(rect, const Rect.fromLTWH(0, 0, 100, 100));
  });

  test('a landscape logo uses the centered square', () {
    final rect = storeLogoCropRect(width: 200, height: 100);
    expect(rect, const Rect.fromLTWH(50, 0, 100, 100));
  });

  test('a portrait logo uses the centered square', () {
    final rect = storeLogoCropRect(width: 100, height: 200);
    expect(rect, const Rect.fromLTWH(0, 50, 100, 100));
  });

  test('an explicit zoom crops the center of a square logo', () {
    final rect = storeLogoCropRect(width: 100, height: 100, scale: 2);
    expect(rect, const Rect.fromLTWH(25, 25, 50, 50));
  });

  testWidgets('a store frame image covers its container', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 120,
              height: 90,
              child: StoreFrameImage(
                image: MemoryImage(_pixel),
                fallback: const Text('missing'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.fit, BoxFit.cover);
    expect(image.alignment, Alignment.center);
    expect(tester.getSize(find.byType(Image)), const Size(120, 90));
    expect(find.text('missing'), findsNothing);
  });
}

final Uint8List _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);
