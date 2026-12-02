import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/account/presentation/admin_profile_phone.dart';
import 'package:foursale_pro/features/add_ad/domain/listing_preview.dart';
import 'package:foursale_pro/features/add_ad/presentation/create_ad_form.dart';
import 'package:foursale_pro/features/add_ad/presentation/listing_preview_screen.dart';
import 'package:foursale_pro/features/ads/domain/listing_specs.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/features/listings/domain/listing_write.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:go_router/go_router.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_listings_repository.dart';

const _png = <int>[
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
  2,
  0,
  0,
  0,
  144,
  119,
  83,
  222,
  0,
  0,
  0,
  12,
  73,
  68,
  65,
  84,
  8,
  215,
  99,
  248,
  15,
  4,
  0,
  9,
  251,
  3,
  253,
  160,
  53,
  129,
  200,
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
];

ListingPreviewData _sample({
  String title = 'Toyota Camry 2020',
  String description =
      'سيارة نظيفة مع وصف طويل يكفي للمعاينة الكاملة قبل النشر.',
  String? district = 'السالمية',
  String? phone = '+96550001122',
}) {
  return ListingPreviewData(
    title: title,
    amount: '2,500',
    currency: 'KWD',
    category: 'المركبات',
    subcategory: 'سيارات',
    country: 'الكويت',
    city: 'حولي',
    district: district,
    description: description,
    specs: const [
      ListingSpec(
        labelEn: 'Make',
        labelAr: 'الشركة',
        valueEn: 'Toyota',
        valueAr: 'تويوتا',
        sortOrder: 1,
        group: specGroupOverview,
      ),
      ListingSpec(
        labelEn: 'Storage',
        labelAr: 'السعة',
        valueEn: '256 GB',
        valueAr: '256 جيجابايت',
        sortOrder: 2,
        group: specGroupDetails,
      ),
    ],
    images: [
      ListingImage(bytes: Uint8List.fromList(_png), mimeType: 'image/png'),
      ListingImage(bytes: Uint8List.fromList(_png), mimeType: 'image/png'),
    ],
    plateCovered: true,
    video: ListingVideo(
      bytes: Uint8List(0),
      mimeType: 'video/mp4',
      durationSeconds: 12,
    ),
    contactPhone: phone,
    categoryEmoji: '🚗',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a district is stored only when the seller chose one', () {
    final plain = listingInsertRow(
      categoryId: 'cat',
      countryId: 'kw',
      cityId: 'city',
      title: 'عنوان كاف',
      description: 'وصف',
      priceKwd: 10,
      attributes: const {},
      contactPhone: '',
    );
    expect(plain.containsKey('district_id'), isFalse);
    expect(plain.containsKey('listing_number'), isFalse);
    final area = listingInsertRow(
      categoryId: 'cat',
      countryId: 'kw',
      cityId: 'city',
      title: 'عنوان كاف',
      description: 'وصف',
      priceKwd: 10,
      attributes: const {},
      contactPhone: '',
      districtId: 'salmiya',
    );
    expect(area['district_id'], 'salmiya');
  });

  test('blank preview text is omitted', () {
    expect(previewText('  '), isNull);
    expect(previewText('السالمية'), 'السالمية');
  });

  testWidgets(
    'the preview shows the entered advertisement, not only the title',
    (tester) async {
      await pumpApp(
        tester,
        size: const Size(390, 844),
        preferences: const {'app.locale': 'ar'},
        router: GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => ListingPreviewScreen(data: _sample()),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('listing-preview-dialog')), findsNothing);
      expect(find.text('2,500 KWD'), findsOneWidget);
      expect(find.text('Toyota Camry 2020'), findsOneWidget);
      final price = tester.getTopLeft(find.text('2,500 KWD'));
      final title = tester.getTopLeft(find.text('Toyota Camry 2020'));
      expect(price.dy, lessThan(title.dy));
      expect(find.text('المركبات'), findsOneWidget);
      expect(find.text('سيارات'), findsOneWidget);
      expect(find.text('الكويت'), findsOneWidget);
      expect(find.text('حولي'), findsOneWidget);
      expect(find.text('السالمية'), findsOneWidget);
      expect(find.text('تويوتا'), findsOneWidget);
      expect(find.text('256 جيجابايت'), findsOneWidget);
      expect(find.textContaining('سيارة نظيفة'), findsOneWidget);
      expect(find.text('+96550001122'), findsOneWidget);
    expect(find.byKey(const Key('listing-preview-image-0')), findsOneWidget);
    expect(find.text('12s'), findsOneWidget);
      expect(find.text('العودة للتعديل'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a narrow preview does not overflow and keeps the form values', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada',
        username: 'ada',
        preferredLanguage: 'ar',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    final listings = ScriptedListingsRepository(
      districts: const [
        ListingDistrict(
          id: 'salmiya',
          cityId: 'capital',
          nameEn: 'Salmiya',
          nameAr: 'السالمية',
        ),
      ],
    );
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(
      tester,
      size: const Size(320, 700),
      preferences: const {'app.locale': 'ar'},
      authRepository: auth,
      listingsRepository: listings,
      router: GoRouter(
        initialLocation: AppRoutes.addAd,
        routes: [
          GoRoute(
            path: AppRoutes.addAd,
            builder: (_, _) => const CreateAdForm(),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('title-field')), 'شقة واسعة');
    await tester.enterText(
      find.byKey(const Key('description-field')),
      'وصف كامل للشقة قبل النشر.',
    );
    await tester.enterText(find.byKey(const Key('price-field')), '900');
    await tester.ensureVisible(find.byKey(const Key('listing-preview')));
    await tester.tap(find.byKey(const Key('listing-preview')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('listing-preview-screen')), findsOneWidget);
    expect(find.text('شقة واسعة'), findsWidgets);
    expect(find.text('900 KWD'), findsOneWidget);
    expect(listings.publishCount, 0);
    await tester.tap(find.byKey(const Key('listing-preview-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('title-field')), findsOneWidget);
    expect(find.text('شقة واسعة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty profile phone is not invented', (tester) async {
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar'},
      router: GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) =>
                const Scaffold(body: AdminProfilePhoneLine(phone: null)),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admin-profile-phone')), findsNothing);
    expect(find.textContaining('+965'), findsNothing);
  });

  testWidgets('an administrator line shows the saved phone', (tester) async {
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar'},
      router: GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(
              body: AdminProfilePhoneLine(phone: '+96551112233'),
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('رقم الهاتف'), findsOneWidget);
    expect(find.textContaining('+96551112233'), findsOneWidget);
  });
}
