import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/di/app_scope.dart';
import 'package:foursale_pro/core/localization/generated/app_localizations.dart';
import 'package:foursale_pro/core/localization/locale_controller.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/core/theme/theme_controller.dart';
import 'package:foursale_pro/features/account/data/account_repository.dart';
import 'package:foursale_pro/features/ads/application/listings_refresh.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/auth/application/auth_controller.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/car_businesses/data/car_business_repository.dart';
import 'package:foursale_pro/features/car_businesses/domain/business_car_listing.dart';
import 'package:foursale_pro/features/car_businesses/domain/car_business.dart';
import 'package:foursale_pro/features/car_businesses/presentation/business_car_form_screen.dart';
import 'package:foursale_pro/features/listings/data/listings_repository.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_chat_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('an empty business car can be published once', (tester) async {
    final repository = _CarRepository();
    await _pump(tester, repository);
    expect(find.text('صور السيارة (اختياري)'), findsOneWidget);
    expect(find.text('السعر (اختياري)'), findsOneWidget);
    expect(find.text('الوصف (اختياري)'), findsOneWidget);
    expect(find.text('نشر الإعلان'), findsOneWidget);
    expect(find.text('الماركة'), findsNothing);
    expect(find.text('العنوان'), findsNothing);
    await tester.tap(find.byKey(const Key('business-car-publish')));
    await tester.pumpAndSettle();
    expect(repository.published, 1);
    expect(repository.lastPrice, '');
    expect(repository.lastDescription, '');
    expect(repository.lastPhotos, isEmpty);
  });

  testWidgets('editing keeps the stored description when only the price changes', (
    tester,
  ) async {
    final repository = _CarRepository(
      record: const BusinessCarRecord(
        id: 'car-1',
        description: 'الوصف المحفوظ',
        priceText: '900',
        photos: [],
      ),
    );
    await _pump(tester, repository, listingId: 'car-1');
    await tester.pumpAndSettle();
    expect(find.text('الوصف (اختياري)'), findsOneWidget);
    expect(_text(tester, 'business-car-description'), 'الوصف المحفوظ');
    expect(_text(tester, 'business-car-price'), '900');
    await tester.enterText(find.byKey(const Key('business-car-price')), '1200');
    await tester.tap(find.byKey(const Key('business-car-publish')));
    await tester.pumpAndSettle();
    expect(repository.saved, 1);
    expect(repository.lastPrice, '1200');
    expect(repository.lastDescription, 'الوصف المحفوظ');
    expect(repository.lastRemoved, isEmpty);
  });

  testWidgets('a failed edit does not show an empty form', (tester) async {
    final repository = _CarRepository(failLoad: true);
    await _pump(tester, repository, listingId: 'car-1');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('business-car-price')), findsNothing);
    expect(find.byKey(const Key('business-car-retry')), findsOneWidget);
  });
}

String _text(WidgetTester tester, String key) {
  return tester.widget<TextField>(find.byKey(Key(key))).controller!.text;
}

Future<void> _pump(
  WidgetTester tester,
  _CarRepository repository, {
  String? listingId,
}) async {
  SharedPreferences.setMockInitialValues({'app.locale': 'ar', 'app.theme': 'light'});
  final preferences = await SharedPreferences.getInstance();
  const locale = Locale('ar');
  await tester.binding.setSurfaceSize(const Size(390, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    AppScope(
      dependencies: AppDependencies(
        localeController: LocaleController(preferences),
        themeController: ThemeController(preferences),
        adsRepository: const EmptyAdsRepository(),
        listingsRefresh: ListingsRefresh(),
        authController: AuthController(
          ScriptedAuthRepository(
            current: const AuthSnapshot(
              phase: AuthPhase.signedIn,
              account: AuthAccount(
                id: 'owner-1',
                email: 'owner@example.com',
                emailConfirmed: true,
                displayName: 'A',
              ),
              event: AuthChangeEvent.initialSession,
            ),
          ),
        ),
        listingsRepository: const UnavailableListingsRepository(),
        accountRepository: const UnavailableAccountRepository(),
        chatRepository: ScriptedChatRepository(),
        carBusinesses: repository,
      ),
      child: MaterialApp(
        locale: locale,
        theme: AppTheme.light(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BusinessCarFormScreen(
          businessId: 'business-1',
          listingId: listingId,
        ),
      ),
    ),
  );
  await tester.pump();
}

class _CarRepository implements CarBusinessRepository {
  _CarRepository({this.record, this.failLoad = false});

  final BusinessCarRecord? record;
  final bool failLoad;
  var published = 0;
  var saved = 0;
  String lastPrice = '';
  String lastDescription = '';
  List<ListingImage> lastPhotos = const [];
  List<String> lastRemoved = const [];

  @override
  Future<String> publishCar({
    required String businessId,
    required String price,
    required String description,
    required List<ListingImage> photos,
  }) async {
    published += 1;
    lastPrice = price;
    lastDescription = description;
    lastPhotos = photos;
    return 'car-new';
  }

  @override
  Future<void> saveCar({
    required String listingId,
    required String price,
    required String description,
    required List<ListingImage> addedPhotos,
    required List<String> removedPhotoIds,
  }) async {
    saved += 1;
    lastPrice = price;
    lastDescription = description;
    lastRemoved = removedPhotoIds;
  }

  @override
  Future<BusinessCarRecord?> loadCar(String listingId) async {
    if (failLoad) throw StateError('save_failed');
    return record;
  }

  @override
  Future<List<CarBusiness>> list({
    required CarBusinessKind kind,
    String query = '',
  }) async => const [];

  @override
  Future<CarBusiness?> bySlug(String slug) async => null;

  @override
  Future<CarBusiness?> mine() async => null;

  @override
  Future<List<CarBusiness>> owned() async => const [];

  @override
  Future<CarBusinessOwnerMatch?> lookupOwner(
    String query, {
    String? exceptBusinessId,
  }) async => null;

  @override
  Future<List<CarBusinessListing>> cars(
    String businessId, {
    bool owner = false,
  }) async => const [];

  @override
  Future<CarBusiness> save({
    required CarBusinessKind kind,
    required String name,
    required String description,
    String? phone,
    String? ownerQuery,
    String? id,
    bool create = false,
    String? location,
    Uint8List? logoBytes,
    String? logoMimeType,
    CarBusinessEditPatch? patch,
    bool removeLogo = false,
  }) => throw StateError('unused');

  @override
  Future<void> deleteCar(String listingId) async {}

  @override
  Future<List<CarBusiness>> pendingAgencies() async => const [];

  @override
  Future<List<CarBusiness>> adminDirectory() async => const [];

  @override
  Future<void> review({required String id, required String decision}) async {}

  @override
  Future<void> deleteBusiness(String id) async {}

  @override
  Future<void> restoreBusiness(String id) async {}
}
