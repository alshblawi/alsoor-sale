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
import 'package:foursale_pro/features/car_businesses/presentation/car_business_screens.dart';
import 'package:foursale_pro/features/listings/data/listings_repository.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_chat_repository.dart';

void main() {
  testWidgets('cancel keeps the business and confirm removes it once', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'app.locale': 'ar',
      'app.theme': 'light',
    });
    final preferences = await SharedPreferences.getInstance();
    final repository = _AdminRepository();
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
                  id: 'admin',
                  email: 'admin@example.com',
                  emailConfirmed: true,
                  displayName: 'Admin',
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
          locale: const Locale('ar'),
          theme: AppTheme.light(const Locale('ar')),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const CarBusinessReviewScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('car-business-delete-business-1')));
    await tester.pumpAndSettle();
    expect(find.text('تأكيد حذف النشاط'), findsOneWidget);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(repository.deleted, 0);
    expect(find.text('تم حذف النشاط بنجاح'), findsNothing);
    await tester.tap(find.byKey(const Key('car-business-delete-business-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('car-business-delete-confirm')));
    await tester.pumpAndSettle();
    expect(repository.deleted, 1);
    expect(find.text('تم حذف النشاط بنجاح'), findsOneWidget);
    expect(find.byKey(const Key('car-business-restore-business-1')), findsOneWidget);
  });
}

class _AdminRepository implements CarBusinessRepository {
  var deleted = 0;
  var removed = false;

  CarBusiness get _business => CarBusiness(
    id: 'business-1',
    ownerId: 'owner-1',
    kind: CarBusinessKind.dealership,
    slug: 'cb-owner',
    name: 'ALSOOR Motors',
    description: '',
    status: 'active',
    approval: CarBusinessApproval.notRequired,
    deletedAt: removed ? DateTime.utc(2026, 11, 24) : null,
  );

  @override
  Future<List<CarBusiness>> adminDirectory() async => [_business];

  @override
  Future<void> deleteBusiness(String id) async {
    deleted += 1;
    removed = true;
  }

  @override
  Future<void> restoreBusiness(String id) async {
    removed = false;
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
  }) => throw UnimplementedError();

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
  }) async => '';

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
  Future<void> review({required String id, required String decision}) async {}
}
