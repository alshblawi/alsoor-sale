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
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/features/car_businesses/presentation/car_business_screens.dart';
import 'package:foursale_pro/features/listings/data/listings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_chat_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final kind in CarBusinessKind.values) {
    for (final english in [false, true]) {
      for (final dark in [false, true]) {
        testWidgets(
          '${kind.name} loads saved details in ${english ? 'English' : 'Arabic'} ${dark ? 'dark' : 'light'} mode',
          (tester) async {
            final repository = _EditorRepository(
              _sample(kind),
              delay: const Duration(milliseconds: 10),
            );
            await _pump(tester, repository, english: english, dark: dark);
            expect(find.byType(CircularProgressIndicator), findsOneWidget);
            expect(find.byKey(const Key('car-business-name')), findsNothing);
            await tester.pump(const Duration(milliseconds: 20));
            await tester.pumpAndSettle();
            expect(_text(tester, 'car-business-name'), 'ALSOOR Motors');
            expect(_text(tester, 'car-business-phone'), '12345678');
            expect(_text(tester, 'car-business-location'), 'Kuwait City');
            expect(_text(tester, 'car-business-description'), 'Showroom');
            expect(
              find.text(english ? 'Remove logo' : 'حذف الشعار'),
              findsOneWidget,
            );
          },
        );
      }
    }
  }

  testWidgets('editing the name does not send the other saved fields', (
    tester,
  ) async {
    final repository = _EditorRepository(_sample(CarBusinessKind.dealership));
    await _pump(tester, repository, english: false, dark: false);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('car-business-name')),
      'North Motors',
    );
    await tester.pump();
    expect(_text(tester, 'car-business-name'), 'North Motors');
    expect(_text(tester, 'car-business-phone'), '12345678');
    await tester.tap(find.byKey(const Key('car-business-save')));
    await tester.pumpAndSettle();
    final patch = repository.lastPatch;
    expect(patch?.name, 'North Motors');
    expect(patch?.phone, isNull);
    expect(patch?.clearPhone, isFalse);
    expect(patch?.description, isNull);
    expect(patch?.location, isNull);
    expect(patch?.removeLogo, isFalse);
    expect(find.text('تم حفظ بيانات النشاط.'), findsOneWidget);
    expect(find.byKey(const Key('car-business-logo')), findsOneWidget);
    expect(find.text('شعار النشاط (اختياري)'), findsNothing);
    expect(_text(tester, 'car-business-phone'), '12345678');
    expect(_text(tester, 'car-business-location'), 'Kuwait City');
    expect(_text(tester, 'car-business-description'), 'Showroom');
  });

  testWidgets('a failed load offers retry and does not open an empty form', (
    tester,
  ) async {
    final repository = _EditorRepository(
      _sample(CarBusinessKind.agency),
      failLoad: true,
    );
    await _pump(tester, repository, english: true, dark: true);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('car-business-load-error')), findsOneWidget);
    expect(find.byKey(const Key('car-business-name')), findsNothing);
    expect(find.byKey(const Key('car-business-save')), findsNothing);
    repository.failLoad = false;
    await tester.tap(find.byKey(const Key('car-business-retry')));
    await tester.pumpAndSettle();
    expect(_text(tester, 'car-business-name'), 'ALSOOR Motors');
  });

  testWidgets('logo removal is saved only after confirmation', (tester) async {
    final repository = _EditorRepository(_sample(CarBusinessKind.rental));
    await _pump(tester, repository, english: false, dark: false);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('car-business-remove-logo')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(TextButton, 'حذف الشعار'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('car-business-save')));
    await tester.pumpAndSettle();
    expect(repository.lastRemoveLogo, isTrue);
    expect(repository.lastLogo, isNull);
    expect(repository.lastPatch?.name, isNull);
    expect(repository.lastPatch?.phone, isNull);
  });

  testWidgets('a failed save keeps the values already on screen', (
    tester,
  ) async {
    final repository = _EditorRepository(
      _sample(CarBusinessKind.dealership),
      failSave: true,
    );
    await _pump(tester, repository, english: true, dark: false);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('car-business-description')),
      'Updated showroom',
    );
    await tester.tap(find.byKey(const Key('car-business-save')));
    await tester.pumpAndSettle();
    expect(_text(tester, 'car-business-description'), 'Updated showroom');
    expect(_text(tester, 'car-business-name'), 'ALSOOR Motors');
    expect(_text(tester, 'car-business-phone'), '12345678');
    expect(_text(tester, 'car-business-location'), 'Kuwait City');
  });
}

String _text(WidgetTester tester, String key) {
  return tester.widget<TextField>(find.byKey(Key(key))).controller!.text;
}

CarBusiness _sample(CarBusinessKind kind) {
  return CarBusiness(
    id: 'business-1',
    ownerId: 'owner-1',
    kind: kind,
    slug: 'cb-owner',
    name: 'ALSOOR Motors',
    description: 'Showroom',
    status: 'active',
    approval: kind == CarBusinessKind.agency
        ? CarBusinessApproval.approved
        : CarBusinessApproval.notRequired,
    phone: '+96512345678',
    location: 'Kuwait City',
    logoUrl: 'https://example.com/logo.png',
    logoPath: 'car-businesses/business-1/logo.jpg',
  );
}

Future<void> _pump(
  WidgetTester tester,
  _EditorRepository repository, {
  required bool english,
  required bool dark,
}) async {
  SharedPreferences.setMockInitialValues({
    'app.locale': english ? 'en' : 'ar',
    'app.theme': dark ? 'dark' : 'light',
  });
  final preferences = await SharedPreferences.getInstance();
  final locale = Locale(english ? 'en' : 'ar');
  await tester.binding.setSurfaceSize(const Size(390, 844));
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
        theme: dark ? AppTheme.dark(locale) : AppTheme.light(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const CarBusinessManageScreen(businessId: 'business-1'),
      ),
    ),
  );
  await tester.pump();
}

class _EditorRepository implements CarBusinessRepository {
  _EditorRepository(
    this.business, {
    this.delay = Duration.zero,
    this.failLoad = false,
    this.failSave = false,
  });

  CarBusiness business;
  Duration delay;
  bool failLoad;
  bool failSave;
  CarBusinessEditPatch? lastPatch;
  bool lastRemoveLogo = false;
  Uint8List? lastLogo;

  @override
  Future<List<CarBusiness>> owned() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (failLoad) throw StateError('load_failed');
    return [business];
  }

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
  }) async {
    lastPatch = patch;
    lastRemoveLogo = removeLogo;
    lastLogo = logoBytes;
    if (failSave) throw StateError('save_failed');
    if (patch?.name != null) {
      business = CarBusiness(
        id: business.id,
        ownerId: business.ownerId,
        kind: business.kind,
        slug: business.slug,
        name: patch!.name!,
        description: business.description,
        status: business.status,
        approval: business.approval,
        phone: business.phone,
        location: business.location,
        logoUrl: removeLogo ? null : business.logoUrl,
        logoPath: removeLogo ? null : business.logoPath,
      );
    }
    return business;
  }

  @override
  Future<List<CarBusinessListing>> cars(
    String businessId, {
    bool owner = false,
  }) async => const [];

  @override
  Future<List<CarBusiness>> list({
    required CarBusinessKind kind,
    String query = '',
  }) async => const [];

  @override
  Future<CarBusiness?> bySlug(String slug) async => null;

  @override
  Future<CarBusiness?> mine() async => business;

  @override
  Future<CarBusinessOwnerMatch?> lookupOwner(
    String query, {
    String? exceptBusinessId,
  }) async => null;

  @override
  Future<void> deleteCar(String listingId) async {}

  @override
  Future<BusinessCarRecord?> loadCar(String listingId) async => null;

  @override
  Future<String> publishCar({
    required String businessId,
    required String price,
    required String description,
    required List<ListingImage> photos,
  }) async => 'listing-1';

  @override
  Future<void> saveCar({
    required String listingId,
    required String price,
    required String description,
    required List<ListingImage> addedPhotos,
    required List<String> removedPhotoIds,
  }) async {}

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
