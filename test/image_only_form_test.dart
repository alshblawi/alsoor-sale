import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/add_ad/presentation/create_ad_form.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:go_router/go_router.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_listings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a service listing can publish from a subcategory and one photo', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada Lovelace',
        username: 'ada',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    final listings = _RecordingListings();
    await pumpApp(
      tester,
      size: const Size(900, 5000),
      authRepository: auth,
      listingsRepository: listings,
      router: GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => CreateAdForm(
              initialPhotos: [
                ListingImage(
                  bytes: Uint8List.fromList(const [1, 2, 3, 4]),
                  mimeType: 'image/png',
                ),
              ],
            ),
          ),
          GoRoute(
            path: AppRoutes.myAds,
            builder: (_, _) => const Scaffold(body: Text('My ads')),
          ),
        ],
      ),
    );

    await tester.tap(find.byKey(const Key('category-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-services')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-hub-services-cleaning')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('title-field')), findsOneWidget);
    expect(find.byKey(const Key('description-field')), findsOneWidget);
    expect(find.byKey(const Key('price-field')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('location-1')), findsOneWidget);
    expect(find.byKey(const Key('video-field')), findsOneWidget);
    expect(find.byKey(const Key('photo-field')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('publish-ad-button')));
    await tester.tap(find.byKey(const Key('publish-ad-button')));
    await tester.pumpAndSettle();

    final draft = listings.draft;
    expect(draft, isNotNull);
    expect(draft!.categorySlug, 'services-cleaning');
    expect(draft.title, 'Cleaning');
    expect(draft.description, isEmpty);
    expect(draft.priceKwd, isNull);
    expect(draft.cityId, isNull);
    expect(draft.countryId, isNull);
    expect(draft.contactPhone, isEmpty);
    expect(draft.images, hasLength(1));
    expect(draft.video, isNull);
  });

  testWidgets('furniture keeps the optional title and price fields', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada Lovelace',
        username: 'ada',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      size: const Size(900, 5000),
      authRepository: auth,
      listingsRepository: _RecordingListings(),
      router: GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const CreateAdForm()),
        ],
      ),
    );
    await tester.tap(find.byKey(const Key('category-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-furniture')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-hub-furniture-living')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('title-field')), findsOneWidget);
    expect(find.byKey(const Key('price-field')), findsOneWidget);
  });
}

class _RecordingListings extends ScriptedListingsRepository {
  ListingDraft? draft;

  @override
  Future<void> publish(
    ListingDraft draft, {
    void Function(int completed, int total)? onProgress,
  }) async {
    this.draft = draft;
    onProgress?.call(draft.images.length, draft.images.length);
  }
}
