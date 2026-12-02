import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_listings_repository.dart';

Finder navItem(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

void main() {
  testWidgets(
    'a signed-in user sees the ad form and cannot publish an empty one',
    (tester) async {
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
      final listings = ScriptedListingsRepository();
      addTearDown(auth.dispose);

      await pumpApp(tester, authRepository: auth, listingsRepository: listings);

      await tester.tap(navItem('Add Ad'));
      await tester.pumpAndSettle();

      expect(find.text('Post your ad'), findsOneWidget);
      expect(find.text('This feature is coming soon.'), findsNothing);
      expect(find.byKey(const Key('title-field')), findsOneWidget);
      expect(find.byKey(const Key('description-field')), findsOneWidget);
      expect(find.byKey(const Key('price-field')), findsOneWidget);
      expect(find.text('Country and location'), findsOneWidget);
      expect(find.text('Location'), findsOneWidget);
      expect(find.text('Add a photo'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('publish-ad-button')));
      await tester.tap(find.byKey(const Key('publish-ad-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('missing-required-fields')), findsOneWidget);
      expect(find.text('Category'), findsWidgets);
      expect(find.text('Photos'), findsWidgets);
      expect(find.text('Add a photo.'), findsOneWidget);
      expect(find.text('Your ad is published.'), findsNothing);
      expect(listings.publishCount, 0);
    },
  );

  testWidgets('a guest cannot reach the publish form', (tester) async {
    await pumpApp(tester);

    await tester.tap(navItem('Add Ad'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in to post an ad.'), findsOneWidget);
    expect(find.byKey(const Key('publish-ad-button')), findsNothing);
    expect(find.text('Your ad is published.'), findsNothing);
  });
}
