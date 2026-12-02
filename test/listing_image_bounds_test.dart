import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/presentation/listing_image_bounds.dart';

void main() {
  test('contain rect follows portrait, landscape, and square photos', () {
    final tall = containedImageRect(
      image: const Size(100, 400),
      viewport: const Size(800, 600),
    );
    expect(tall.height, 600);
    expect(tall.width, 150);
    expect(tall.left, 325);
    expect(tall.top, 0);

    final wide = containedImageRect(
      image: const Size(600, 300),
      viewport: const Size(300, 600),
    );
    expect(wide.width, 300);
    expect(wide.height, 150);
    expect(wide.left, 0);
    expect(wide.top, 225);

    final square = containedImageRect(
      image: const Size(500, 500),
      viewport: const Size(240, 240),
    );
    expect(square, const Rect.fromLTWH(0, 0, 240, 240));

    expect(
      containedImageRect(image: Size.zero, viewport: const Size(100, 100)),
      Rect.zero,
    );
  });
}
