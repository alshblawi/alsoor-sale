import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/account/domain/account_models.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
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

  OwnedListing listing() {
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

  testWidgets('the owner confirms before deleting an advertisement', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(profile: owner);
    addTearDown(auth.dispose);
    final listings = _DeletingListings();
    await pumpApp(
      tester,
      authRepository: auth,
      listingsRepository: listings,
      accountRepository: ScriptedAccountRepository(myListings: [listing()]),
      initialLocation: AppRoutes.myAds,
    );
    await tester.pumpAndSettle();

    expect(find.text('Delete Advertisement'), findsOneWidget);
    await tester.tap(find.byKey(const Key('delete-advertisement-listing-1')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('delete-advertisement-dialog')),
      findsOneWidget,
    );
    expect(find.text('Delete this advertisement?'), findsOneWidget);
    expect(
      find.text('This removes the ad from ALSOOR. This cannot be undone.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(listings.removed, isEmpty);

    await tester.tap(find.byKey(const Key('delete-advertisement-listing-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete-advertisement-confirm')));
    await tester.pumpAndSettle();
    expect(listings.removed, ['listing-1']);
    expect(find.text('The ad was deleted.'), findsOneWidget);
  });
}

class _DeletingListings extends ScriptedListingsRepository {
  final removed = <String>[];

  @override
  Future<void> remove(String id) async {
    removed.add(id);
  }
}
