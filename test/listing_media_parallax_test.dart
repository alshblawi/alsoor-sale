import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/ads/presentation/listing_media_slider.dart';

void main() {
  Future<void> pumpSlider(
    WidgetTester tester, {
    bool reduceMotion = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(disableAnimations: reduceMotion),
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const Scaffold(
          body: ListingMediaSlider(
            imageUrls: [
              'https://example.test/a.jpg',
              'https://example.test/b.jpg',
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('gallery keeps counter, rounded clip and parallax pages', (
    tester,
  ) async {
    await pumpSlider(tester);
    await tester.pump();

    expect(find.byType(PageView), findsOneWidget);
    expect(find.byType(ClipRRect), findsWidgets);
    expect(find.byKey(const Key('listing-media-parallax')), findsWidgets);
    expect(find.byType(RepaintBoundary), findsWidgets);
    expect(find.textContaining('/'), findsOneWidget);
    final pageView = tester.widget<PageView>(find.byType(PageView));
    expect(pageView.controller?.viewportFraction, 1.0);
  });

  testWidgets('reduced motion disables parallax transforms', (tester) async {
    await pumpSlider(tester, reduceMotion: true);
    await tester.pump();

    expect(find.byType(PageView), findsOneWidget);
    expect(find.byKey(const Key('listing-media-parallax')), findsNothing);
  });
}
