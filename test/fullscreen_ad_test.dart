import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/data/fullscreen_ad.dart';
import 'package:foursale_pro/features/ads/presentation/fullscreen_ad_overlay.dart';

void main() {
  test('a session hides a campaign and a daily hide lasts for that day', () {
    final excluded = excludedFullscreenAds(
      seenThisSession: {'session-ad'},
      dailySeenOn: {'daily-ad': '2026-11-30', 'old-ad': '2026-11-29'},
      today: '2026-11-30',
    );
    expect(excluded, containsAll(['session-ad', 'daily-ad']));
    expect(excluded, isNot(contains('old-ad')));
  });

  testWidgets('the ad fills the screen, keeps its shape, and closes at once', (
    tester,
  ) async {
    var closed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: FullscreenAdOverlay(
          ad: FullscreenCreative(
            id: 'ad-1',
            bytes: _png,
            destinationUrl: null,
            frequency: 'session',
          ),
          onClose: () => closed = true,
        ),
      ),
    );
    await tester.pump();
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.fit, BoxFit.contain);
    final close = tester.widget<IconButton>(
      find.byKey(const Key('fullscreen-ad-close')),
    );
    expect(close.onPressed, isNotNull);
    await tester.tap(find.byKey(const Key('fullscreen-ad-close')));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
  });
}

/// A 1×1 transparent PNG.
final _png = Uint8List.fromList([
  137,
  80,
  78,
  71,
  13,
  10,
  26,
  10,
  0,
  0,
  0,
  13,
  73,
  72,
  68,
  82,
  0,
  0,
  0,
  1,
  0,
  0,
  0,
  1,
  8,
  6,
  0,
  0,
  0,
  31,
  21,
  196,
  137,
  0,
  0,
  0,
  10,
  73,
  68,
  65,
  84,
  120,
  156,
  99,
  0,
  1,
  0,
  0,
  5,
  0,
  1,
  13,
  10,
  45,
  180,
  0,
  0,
  0,
  0,
  73,
  69,
  78,
  68,
  174,
  66,
  96,
  130,
]);
