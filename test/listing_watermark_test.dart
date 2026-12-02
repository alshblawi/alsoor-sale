import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/ads/presentation/listing_image_bounds.dart';
import 'package:foursale_pro/features/ads/presentation/listing_media_slider.dart';
import 'package:foursale_pro/features/ads/presentation/listing_photo_viewer.dart';
import 'package:foursale_pro/features/ads/presentation/listing_watermark.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/ad_card.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';

void main() {
  const photo = 'https://example.test/camry.jpg';

  Future<void> pump(WidgetTester tester, Widget home) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: home),
      ),
    );
  }

  testWidgets('grid cards watermark a real photo and not the logo fallback', (
    tester,
  ) async {
    final car = Ad(
      id: 'car',
      title: 'Blue Camry',
      price: 1500,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.vehicles,
      createdAt: DateTime.utc(2026, 2, 2),
      imageUrls: const [photo],
    );
    final empty = Ad(
      id: 'bike',
      title: 'Night bike',
      price: 400,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.vehicles,
      createdAt: DateTime.utc(2026, 2, 1),
    );

    await pump(
      tester,
      ListView(
        children: [
          AdCard(ad: car),
          AdCard(ad: empty),
        ],
      ),
    );
    await tester.pump();

    final carCard = find.widgetWithText(AdCard, 'Blue Camry');
    final bikeCard = find.widgetWithText(AdCard, 'Night bike');
    expect(
      find.descendant(
        of: carCard,
        matching: find.byKey(const Key('listing-image-watermark')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: bikeCard,
        matching: find.byKey(const Key('listing-image-watermark')),
      ),
      findsNothing,
    );
    expect(find.text(ListingImageWatermark.label), findsOneWidget);
    expect(_watermarkLogos(tester), [ListingImageWatermark.logoAsset]);
    expect(_exportIcons(tester), isEmpty);
  });

  testWidgets('the gallery watermark sits on the image and zooms with it', (
    tester,
  ) async {
    final previous = listingImageSize;
    listingImageSize = (_) async => const Size(100, 400);
    addTearDown(() => listingImageSize = previous);

    await pump(
      tester,
      const ListingMediaSlider(imageUrls: [photo], fallbackEmoji: '🚗'),
    );
    await tester.pump();

    expect(find.byKey(const Key('listing-image-watermark')), findsOneWidget);
    expect(_exportIcons(tester), isEmpty);

    await tester.tap(find.byType(NetworkListingImage));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(ListingPhotoViewer), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(InteractiveViewer),
        matching: find.byKey(const Key('listing-image-watermark')),
      ),
      findsOneWidget,
    );
    final frame = tester.getRect(find.byKey(const Key('listing-photo-frame')));
    final bounds = tester.getRect(
      find.byKey(const Key('listing-watermark-bounds')),
    );
    final expected = containedImageRect(
      image: const Size(100, 400),
      viewport: frame.size,
    );
    expect(bounds.left, closeTo(frame.left + expected.left, 0.5));
    expect(bounds.top, closeTo(frame.top + expected.top, 0.5));
    expect(bounds.width, closeTo(expected.width, 0.5));
    expect(bounds.height, closeTo(expected.height, 0.5));
    expect(bounds.right, lessThan(frame.right - 8));
    expect(find.text(ListingImageWatermark.label), findsWidgets);
    expect(_exportIcons(tester), isEmpty);

    final before = tester.getTopLeft(
      find.byKey(const Key('listing-watermark-bounds')),
    );
    await tester.tap(find.byType(InteractiveViewer));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byType(InteractiveViewer));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester.getTopLeft(find.byKey(const Key('listing-watermark-bounds'))),
      isNot(equals(before)),
    );
  });

  testWidgets('a newly chosen photo is watermarked without a new file', (
    tester,
  ) async {
    await pump(
      tester,
      const SizedBox(
        width: 96,
        height: 96,
        child: ListingWatermarkedPhoto(
          child: ColoredBox(color: Color(0xFF224466)),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('listing-image-watermark')), findsOneWidget);
    expect(find.text(ListingImageWatermark.label), findsOneWidget);
    expect(
      _watermarkLogos(tester),
      everyElement(ListingImageWatermark.logoAsset),
    );
  });
}

Iterable<String> _watermarkLogos(WidgetTester tester) {
  return tester
      .widgetList<Image>(
        find.descendant(
          of: find.byKey(const Key('listing-image-watermark')),
          matching: find.byType(Image),
        ),
      )
      .map((image) => image.image)
      .whereType<AssetImage>()
      .map((image) => image.assetName);
}

Iterable<IconData> _exportIcons(WidgetTester tester) {
  bool blocked(IconData? icon) {
    return icon == Icons.download ||
        icon == Icons.download_rounded ||
        icon == Icons.file_download ||
        icon == Icons.file_download_outlined ||
        icon == Icons.save_alt ||
        icon == Icons.save_alt_rounded ||
        icon == Icons.ios_share ||
        icon == Icons.share ||
        icon == Icons.share_rounded ||
        icon == Icons.share_outlined;
  }

  return tester
      .widgetList<Icon>(find.byType(Icon))
      .map((icon) => icon.icon)
      .whereType<IconData>()
      .where(blocked);
}
