import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/generated/app_localizations.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/ads/presentation/listing_photo_viewer.dart';
import 'package:foursale_pro/features/car_businesses/domain/business_car_display.dart';
import 'package:foursale_pro/features/car_businesses/domain/car_business.dart';
import 'package:foursale_pro/features/car_businesses/presentation/business_profile_view.dart';

void main() {
  test('business car prices keep grouping and drop only redundant zeros', () {
    expect(formatBusinessCarPrice(8766), '8,766');
    expect(formatBusinessCarPrice(8766.0), '8,766');
    expect(formatBusinessCarPrice(15000), '15,000');
    expect(formatBusinessCarPrice(250000), '250,000');
    expect(formatBusinessCarPrice(500), '500');
    expect(formatBusinessCarPrice(1000000), '1,000,000');
    expect(formatBusinessCarPrice(10.5), '10.5');
    expect(formatBusinessCarPrice(10.05), '10.05');
    expect(formatBusinessCarPrice(10.005), '10.005');
    expect(formatBusinessCarPrice(null), isNull);
  });

  test('technical placeholders stay hidden and a real condition stays', () {
    expect(publicBusinessCarCondition('not_applicable', 'en'), isNull);
    expect(publicBusinessCarCondition('null', 'ar'), isNull);
    expect(publicBusinessCarCondition('undefined', 'en'), isNull);
    expect(publicBusinessCarCondition('unknown', 'en'), isNull);
    expect(publicBusinessCarCondition('used', 'en'), 'Used');
    expect(publicBusinessCarCondition('used', 'ar'), 'مستعمل');
    expect(publicBusinessCarText('not_applicable'), isEmpty);
    expect(publicBusinessCarText('سيارة نظيفة'), 'سيارة نظيفة');
  });

  test('the vehicle photo is used and the business logo is not', () {
    final path = firstBusinessCarPhotoPath([
      {
        'media_type': 'image',
        'storage_path': 'car-businesses/office/logo.jpg',
        'mime_type': 'image/jpeg',
        'position': 0,
      },
      {
        'media_type': 'image',
        'storage_path': 'listing-1/photo.jpg',
        'mime_type': 'image/jpeg',
        'position': 1,
      },
    ]);
    expect(path, 'listing-1/photo.jpg');
    expect(firstBusinessCarPhotoPath(null), isNull);
    expect(
      firstBusinessCarPhotoPath([
        {
          'media_type': 'image',
          'storage_path': 'listing-1/first.jpg',
          'position': 0,
        },
        {
          'media_type': 'image',
          'storage_path': 'listing-1/second.jpg',
          'position': 2,
        },
      ]),
      'listing-1/first.jpg',
    );
  });

  testWidgets('a car card shows the photo and the grouped price', (tester) async {
    await tester.pumpWidget(
      _app(
        BusinessCarAdCard(
          car: const CarBusinessListing(
            id: 'car-1',
            title: 'سيارة للبيع',
            status: 'active',
            description: 'سيارة نظيفة',
            priceKwd: 8766,
            condition: 'not_applicable',
            imageUrl: 'https://example.supabase.co/storage/v1/object/public/listing-images/car-1/photo.jpg',
          ),
          onTap: () {},
        ),
      ),
    );
    expect(find.text('8,766'), findsOneWidget);
    expect(find.text('سيارة للبيع'), findsOneWidget);
    expect(find.text('سيارة نظيفة'), findsOneWidget);
    expect(find.textContaining('not_applicable'), findsNothing);
    expect(find.textContaining('KWD'), findsNothing);
    expect(find.textContaining('د.ك'), findsNothing);
    final image = tester.widget<NetworkListingImage>(find.byType(NetworkListingImage));
    expect(image.url, contains('listing-images/car-1/photo.jpg'));
    expect(image.url, isNot(contains('car-businesses')));
    expect(find.byIcon(Icons.storefront_outlined), findsNothing);
    await tester.tap(find.byKey(const Key('business-car-card-car-1')));
  });

  testWidgets('a car without a photo or price stays neutral', (tester) async {
    await tester.pumpWidget(
      _app(
        BusinessCarAdCard(
          car: const CarBusinessListing(
            id: 'car-2',
            title: 'سيارة للإيجار',
            status: 'active',
            description: 'not_applicable',
            priceKwd: null,
          ),
          onTap: _noop,
        ),
      ),
    );
    expect(find.text('15,000'), findsNothing);
    expect(find.text('السعر غير محدد'), findsOneWidget);
    expect(find.textContaining('not_applicable'), findsNothing);
    expect(find.byKey(const Key('business-car-placeholder')), findsOneWidget);
    expect(find.byType(NetworkListingImage), findsNothing);
    expect(find.text('15,000'), findsNothing);
  });

  testWidgets('15000 is shown as 15,000', (tester) async {
    await tester.pumpWidget(
      _app(
        BusinessCarAdCard(
          car: const CarBusinessListing(
            id: 'car-3',
            title: 'سيارة للبيع',
            status: 'active',
            priceKwd: 15000,
          ),
          onTap: _noop,
        ),
      ),
    );
    expect(find.text('15,000'), findsOneWidget);
    expect(find.textContaining('.0'), findsNothing);
  });

  testWidgets('two car cards fit a phone width', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _app(
        BusinessCarGrid(
          cars: const [
            CarBusinessListing(
              id: 'a',
              title: 'سيارة للبيع',
              status: 'active',
              description: 'وصف قصير',
              priceKwd: 8766,
            ),
            CarBusinessListing(
              id: 'b',
              title: 'سيارة للإيجار',
              status: 'active',
              priceKwd: 15000,
            ),
          ],
          onOpen: (_) {},
        ),
      ),
    );
    expect(find.text('8,766'), findsOneWidget);
    expect(find.text('15,000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long business description wraps under the name', (tester) async {
    const description = 'هذا وصف طويل جداً لمكتب السيارات يتحدث عن الخدمات والموقع وساعات العمل والسيارات المتاحة للبيع والتأجير دون أن يختلط مع الشعار أو أزرار الاتصال.';
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _app(
        BusinessProfileHeader(
          business: CarBusiness(
            id: 'office-1',
            ownerId: 'owner-1',
            kind: CarBusinessKind.dealership,
            slug: 'office',
            name: 'مكتب النور',
            description: description,
            status: 'active',
            approval: CarBusinessApproval.notRequired,
            phone: '+96512345678',
            logoUrl: 'https://example.supabase.co/storage/v1/object/public/store-images/car-businesses/office-1/logo.jpg',
          ),
          official: 'وكالة رسمية',
        ),
      ),
    );
    expect(find.text('مكتب النور'), findsOneWidget);
    expect(find.text('12345678'), findsOneWidget);
    expect(find.text('+965'), findsNothing);
    expect(find.text('اتصال'), findsOneWidget);
    expect(find.text('واتساب'), findsOneWidget);
    final box = tester.renderObject<RenderParagraph>(find.byKey(const Key('business-profile-description')));
    expect(box.size.width, lessThanOrEqualTo(390));
    expect(box.size.height, greaterThan(48));
    expect(box.didExceedMaxLines, isFalse);
  });
}

void _noop() {}

Widget _app(Widget child) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.light(const Locale('ar')),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}
