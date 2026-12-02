import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:go_router/go_router.dart';

import 'helpers/pump_app.dart';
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

  EditableListing listing({
    required String slug,
    Map<String, Object> attributes = const {},
    String? condition,
  }) {
    return EditableListing(
      id: 'listing-4',
      title: 'Oak desk',
      description: 'Solid oak',
      priceKwd: 40,
      status: 'active',
      categoryId: 'category-1',
      categorySlug: slug,
      countryId: 'kw',
      cityId: 'capital',
      attributes: attributes,
      contactPhone: '+96550000000',
      condition: condition,
      images: const [
        StoredListingImage(
          id: 'photo-1',
          url: 'https://example.test/desk.jpg',
          position: 0,
        ),
      ],
    );
  }

  testWidgets('saving a single-step listing persists without changing steps', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(profile: owner);
    addTearDown(auth.dispose);
    final listings = _SavingListings()..editable = listing(slug: 'furniture');
    await pumpApp(tester, authRepository: auth, listingsRepository: listings);
    await tester.pumpAndSettle();
    GoRouter.of(
      tester.element(find.byType(NavigationBar)),
    ).push(AppRoutes.editAdPath('listing-4'));
    await tester.pumpAndSettle();

    final save = find.byKey(const Key('edit-listing-save'));
    await tester.scrollUntilVisible(
      save,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(listings.updates, hasLength(1));
    expect(listings.updates.single.id, 'listing-4');
    expect(listings.updates.single.categorySlug, 'furniture');
    expect(listings.updates.single.title, 'Oak desk');
    expect(find.text('Changes saved successfully'), findsOneWidget);
    expect(find.byKey(const Key('vehicle-step-label')), findsNothing);
  });

  testWidgets('changing the subcategory keeps the listing id', (tester) async {
    final auth = RestoredSessionRepository(profile: owner);
    addTearDown(auth.dispose);
    final listings = _SavingListings()..editable = listing(slug: 'furniture');
    await pumpApp(tester, authRepository: auth, listingsRepository: listings);
    await tester.pumpAndSettle();
    GoRouter.of(
      tester.element(find.byType(NavigationBar)),
    ).push(AppRoutes.editAdPath('listing-4'));
    await tester.pumpAndSettle();

    final subcategory = find.byKey(
      const ValueKey<String>('edit-subcategory-furniture'),
    );
    await tester.scrollUntilVisible(
      subcategory,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(subcategory);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Living Rooms').last);
    await tester.pumpAndSettle();

    final save = find.byKey(const Key('edit-listing-save'));
    await tester.scrollUntilVisible(
      save,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(listings.updates, hasLength(1));
    expect(listings.updates.single.id, 'listing-4');
    expect(listings.updates.single.categorySlug, 'furniture-living');
  });

  testWidgets('saving a vehicle listing from the last step does not go back', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(profile: owner);
    addTearDown(auth.dispose);
    final listings = _SavingListings()
      ..editable = listing(
        slug: 'vehicles-used-cars',
        condition: 'used',
        attributes: const {
          'make': 'toyota',
          'model': 'Camry',
          'year': 2020,
          'manufacturer_origin': 'jp',
        },
      );
    await pumpApp(tester, authRepository: auth, listingsRepository: listings);
    await tester.pumpAndSettle();
    GoRouter.of(
      tester.element(find.byType(NavigationBar)),
    ).push(AppRoutes.editAdPath('listing-4'));
    await tester.pumpAndSettle();

    final continueButton = find.byKey(const Key('vehicle-continue'));
    expect(continueButton, findsOneWidget);
    await tester.scrollUntilVisible(
      continueButton,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 2'), findsOneWidget);

    final save = find.byKey(const Key('edit-listing-save'));
    await tester.scrollUntilVisible(
      save,
      240,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(save);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(listings.updates, hasLength(1));
    expect(listings.updates.single.id, 'listing-4');
    expect(find.byKey(const Key('vehicle-continue')), findsNothing);
  });
}

class _SavingListings extends ScriptedListingsRepository {
  EditableListing? editable;
  final updates = <ListingUpdate>[];

  @override
  Future<EditableListing> fetchEditable(String id) async {
    final listing = editable;
    if (listing == null || listing.id != id) {
      throw StateError('Missing listing $id');
    }
    return listing;
  }

  @override
  Future<void> save(ListingUpdate update) async {
    updates.add(update);
  }
}
