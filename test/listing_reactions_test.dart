import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/account/domain/account_models.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/ads/presentation/compare_screen.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_account_repository.dart';
import 'helpers/scripted_auth_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('listing details hide the likes control', (tester) async {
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
      authRepository: auth,
      accountRepository: ScriptedAccountRepository()
        ..reactionStore['ad-1'] = const ListingReactionSummary(
          upCount: 2,
          downCount: 1,
        ),
      adsRepository: _Ads([_ad(ownerId: 'user-2')]),
      initialLocation: AppRoutes.listingPath('ad-1'),
    );

    expect(find.text('A lamp'), findsOneWidget);
    expect(find.byType(CompareListingButton), findsOneWidget);
    expect(find.byKey(const Key('listing-reaction-up')), findsNothing);
    expect(find.textContaining('👍'), findsNothing);
  });

  testWidgets('the owner listing also hides the likes control', (tester) async {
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
      authRepository: auth,
      accountRepository: ScriptedAccountRepository()
        ..reactionStore['ad-1'] = const ListingReactionSummary(
          upCount: 4,
          downCount: 0,
        ),
      adsRepository: _Ads([_ad(ownerId: 'user-1')]),
      initialLocation: AppRoutes.listingPath('ad-1'),
    );

    expect(find.text('A lamp'), findsOneWidget);
    expect(find.byKey(const Key('listing-reaction-up')), findsNothing);
    expect(find.textContaining('👍'), findsNothing);
    expect(find.text("You can't react to your own listing."), findsNothing);
  });

  testWidgets('my listings shows the stored reaction counts', (tester) async {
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
      authRepository: auth,
      accountRepository: ScriptedAccountRepository(
        myListings: [
          OwnedListing(
            id: 'ad-9',
            title: 'Lamp',
            status: 'active',
            priceKwd: 5,
            cityEn: 'Kuwait',
            cityAr: 'الكويت',
            createdAt: DateTime.utc(2026),
            expiresAt: DateTime.utc(2027),
            reactionUpCount: 4,
            reactionDownCount: 1,
          ),
        ],
      ),
    );

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-row-listings')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('listing-reactions-ad-9')), findsOneWidget);
    expect(find.textContaining('👍 4'), findsOneWidget);
    expect(find.textContaining('👎 1'), findsOneWidget);
  });
}

Ad _ad({required String ownerId}) {
  return Ad(
    id: 'ad-1',
    title: 'Lamp',
    price: 10,
    currency: 'KWD',
    cityEn: 'Kuwait',
    cityAr: 'الكويت',
    category: AdCategory.electronics,
    createdAt: DateTime.utc(2026),
    ownerId: ownerId,
    description: 'A lamp',
  );
}

class _Ads implements AdsRepository {
  _Ads(this.ads);

  final List<Ad> ads;

  @override
  Future<List<Ad>> fetchNewest({int limit = 20}) async => ads;

  @override
  Future<List<Ad>> fetchRecommended({int limit = 20}) async => ads;

  @override
  Future<List<Ad>> fetchByCategory(
    AdCategory category, {
    String? subcategorySlug,
  }) async => ads;

  @override
  Future<List<Ad>> search(String query) async => ads;

  @override
  Future<Ad?> fetchById(String id) async {
    for (final ad in ads) {
      if (ad.id == id) return ad;
    }
    return null;
  }

  @override
  Future<void> startChat(String listingId) async {}
}
