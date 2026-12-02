import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:foursale_pro/features/account/domain/account_models.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/listings/domain/listing_failure.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_account_repository.dart';
import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_listings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const owner = UserProfile(
    id: 'user-1',
    displayName: 'Ada Lovelace',
    username: 'ada',
    preferredLanguage: 'en',
    status: 'active',
    suspendedUntil: null,
  );

  OwnedListing activeListing() {
    return OwnedListing(
      id: 'listing-1',
      title: 'Desk',
      status: 'active',
      priceKwd: 10,
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      createdAt: DateTime.utc(2026, 1, 1),
      expiresAt: DateTime.utc(2027, 1, 1),
    );
  }

  testWidgets('marking a listing sold asks before it changes status', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(profile: owner);
    addTearDown(auth.dispose);
    final listings = _StatusListings();
    await pumpApp(
      tester,
      authRepository: auth,
      listingsRepository: listings,
      accountRepository: ScriptedAccountRepository(
        myListings: [activeListing()],
      ),
      initialLocation: AppRoutes.myAds,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('mark-sold-listing-1')));
    await tester.pumpAndSettle();
    expect(find.text('Confirm the sale'), findsOneWidget);
    expect(
      find.text('Are you sure you want to mark this listing as sold?'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(listings.sold, isEmpty);

    await tester.tap(find.byKey(const Key('mark-sold-listing-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-sold')));
    await tester.pumpAndSettle();
    expect(listings.sold, ['listing-1']);
    expect(find.text('The listing is marked as sold.'), findsOneWidget);
  });

  testWidgets('the sold confirmation uses the required Arabic copy', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada Lovelace',
        username: 'ada',
        preferredLanguage: 'ar',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      listingsRepository: _StatusListings(),
      accountRepository: ScriptedAccountRepository(
        myListings: [activeListing()],
      ),
      preferences: const {'app.locale': 'ar'},
      initialLocation: AppRoutes.myAds,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mark-sold-listing-1')));
    await tester.pumpAndSettle();
    expect(find.text('تأكيد البيع'), findsOneWidget);
    expect(
      find.text('هل أنت متأكد أنك تبي تحدد الإعلان كتم البيع؟'),
      findsOneWidget,
    );
    expect(find.text('تأكيد'), findsOneWidget);
    expect(find.text('إلغاء'), findsOneWidget);
  });

  testWidgets(
    'edit listing restores a sold ad through the existing status call',
    (tester) async {
      final auth = RestoredSessionRepository(profile: owner);
      addTearDown(auth.dispose);
      final listings = _StatusListings()
        ..editable = EditableListing(
          id: 'listing-9',
          title: 'Desk',
          description: 'Oak desk',
          priceKwd: 25,
          status: 'sold',
          categoryId: 'furniture',
          categorySlug: 'furniture',
          countryId: 'kw',
          cityId: 'capital',
          attributes: const {},
          images: const [
            StoredListingImage(
              id: 'photo-1',
              url: 'https://example.test/desk.jpg',
              position: 0,
            ),
          ],
        );
      await pumpApp(tester, authRepository: auth, listingsRepository: listings);
      await tester.pumpAndSettle();
      GoRouter.of(
        tester.element(find.byType(NavigationBar)),
      ).push(AppRoutes.editAdPath('listing-9'));
      await tester.pumpAndSettle();
      expect(find.text('تم البيع'), findsNothing);
      final button = find.byKey(const Key('edit-mark-available'));
      await tester.scrollUntilVisible(
        button,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(listings.available, ['listing-9']);
      expect(listings.saved, isEmpty);
    },
  );

  testWidgets('a failed restore stays on the listing and shows the error', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(profile: owner);
    addTearDown(auth.dispose);
    final listings = _StatusListings()
      ..failAvailable = true
      ..editable = EditableListing(
        id: 'listing-9',
        title: 'Desk',
        description: 'Oak desk',
        priceKwd: 25,
        status: 'sold',
        categoryId: 'furniture',
        categorySlug: 'furniture',
        countryId: 'kw',
        cityId: 'capital',
        attributes: const {},
        images: const [],
      );
    await pumpApp(
      tester,
      authRepository: auth,
      listingsRepository: listings,
      initialLocation: AppRoutes.editAdPath('listing-9'),
    );
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('edit-mark-available'));
    await tester.scrollUntilVisible(
      button,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(listings.available, isEmpty);
    expect(find.text('Sign in to publish an ad.'), findsOneWidget);
    expect(find.byKey(const Key('edit-mark-available')), findsOneWidget);
  });
}

class _StatusListings extends ScriptedListingsRepository {
  final sold = <String>[];
  final available = <String>[];
  final saved = <String>[];
  var failAvailable = false;
  EditableListing? editable;

  @override
  Future<EditableListing> fetchEditable(String id) async {
    final listing = editable;
    if (listing == null || listing.id != id) {
      throw StateError('Missing listing $id');
    }
    return listing;
  }

  @override
  Future<void> markSold(String id) async {
    sold.add(id);
  }

  @override
  Future<void> markAvailable(String id) async {
    if (failAvailable) {
      throw const ListingFailure(ListingFailureKind.notAuthenticated);
    }
    available.add(id);
  }

  @override
  Future<void> save(ListingUpdate update) async {
    saved.add(update.id);
  }
}
