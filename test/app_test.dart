import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/advertising_banner_section.dart';
import 'package:foursale_pro/features/categories/presentation/widgets/category_tile.dart';

import 'helpers/pump_app.dart';

Finder navItem(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

void main() {
  group('Home', () {
    testWidgets('shows search and recommended ads only', (tester) async {
      await pumpApp(tester);

      expect(tester.widget<Title>(find.byType(Title)).title, 'ALSOOR SALE');
      expect(find.text('Search cars, apartments, phones…'), findsOneWidget);
      expect(find.byType(CategoryTile).hitTestable(), findsNothing);
      expect(find.byType(AdvertisingBannerSection), findsOneWidget);
      expect(find.byKey(const Key('vehicle-origin-heading')), findsNothing);
      final slider = tester
          .getTopLeft(find.byType(AdvertisingBannerSection))
          .dy;
      final recommended = tester.getTopLeft(find.text('Vehicles')).dy;
      expect(slider, lessThan(recommended));
      expect(find.text('See all').hitTestable(), findsNothing);
      expect(find.text('Newest ads').hitTestable(), findsNothing);
      expect(find.text('Vehicles').hitTestable(), findsOneWidget);
      expect(find.text('No ads in Vehicles yet').hitTestable(), findsOneWidget);
    });

    testWidgets('opens a category and shows its empty state', (tester) async {
      await pumpApp(tester);

      await tester.tap(navItem('Categories'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vehicles').hitTestable());
      await tester.pumpAndSettle();

      expect(find.text('New Cars'), findsOneWidget);
      expect(find.byType(AdvertisingBannerSection), findsNothing);
      expect(find.byKey(const Key('vehicle-origin-heading')), findsOneWidget);
      expect(find.byKey(const Key('vehicle-origin-us')), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('search shows a no-results state', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('Search cars, apartments, phones…'));
      await tester.pumpAndSettle();
      expect(find.text('Find what you need'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'iPhone');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(find.text('No results'), findsOneWidget);
    });
  });

  testWidgets('bottom navigation switches between the five tabs', (
    tester,
  ) async {
    await pumpApp(tester);

    for (final label in ['Home', 'Categories', 'Add Ad', 'Chats', 'Profile']) {
      expect(navItem(label), findsOneWidget, reason: label);
    }

    await tester.tap(navItem('Categories'));
    await tester.pumpAndSettle();
    expect(find.text('Explore 17 categories'), findsOneWidget);
    expect(find.byType(CategoryTile).hitTestable(), findsNWidgets(17));
    for (final label in [
      'Vehicles',
      'Real Estate',
      'Electronics',
      'Contracting',
      'Services',
      'Camping',
      'Sports',
      'Animals',
      'Fashion',
      'Games',
      'Agriculture, Nurseries & Gardens',
      'Gifts',
      'Furniture',
      'Jobs',
      'Education',
      'Miscellaneous',
    ]) {
      expect(find.text(label).hitTestable(), findsOneWidget, reason: label);
    }

    await tester.tap(navItem('Add Ad'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to post an ad.'), findsOneWidget);
    expect(find.text('Post your ad'), findsNothing);

    await tester.tap(navItem('Chats'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to read and send messages.'), findsOneWidget);
    expect(find.text('No conversations yet'), findsNothing);

    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Guest'), findsOneWidget);

    await tester.tap(navItem('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Vehicles'), findsOneWidget);
  });

  group('Localization', () {
    testWidgets('switching to Arabic flips to RTL and persists', (
      tester,
    ) async {
      final prefs = await pumpApp(tester);
      // pumpApp seeds English for non-first-launch fixtures so existing
      // English finders keep working; Arabic remains the product default.
      expect(prefs.getString('app.locale'), 'en');
      expect(
        Directionality.of(tester.element(find.byType(NavigationBar))),
        TextDirection.ltr,
      );

      await tester.tap(navItem('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Preferences'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('app-back')));
      await tester.pumpAndSettle();

      expect(
        Directionality.of(tester.element(find.byType(NavigationBar))),
        TextDirection.rtl,
      );
      expect(navItem('الرئيسية'), findsOneWidget);
      expect(find.text('زائر'), findsOneWidget);
      expect(prefs.getString('app.locale'), 'ar');

      await tester.tap(find.byKey(const Key('profile-row-preferences')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('app-back')));
      await tester.pumpAndSettle();
      expect(navItem('Home'), findsOneWidget);
      expect(prefs.getString('app.locale'), 'en');
    });

    testWidgets('restores the saved Arabic locale on launch', (tester) async {
      await pumpApp(tester, preferences: {'app.locale': 'ar'});

      expect(find.byKey(const Key('home-vehicles-section')), findsOneWidget);
      expect(find.text('أحدث الإعلانات').hitTestable(), findsNothing);
      await tester.tap(navItem('الأقسام'));
      await tester.pumpAndSettle();
      expect(find.text('المركبات').hitTestable(), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(NavigationBar))),
        TextDirection.rtl,
      );
    });
  });

  testWidgets('wide screens keep the mobile navigation bar', (tester) async {
    await pumpApp(tester, size: const Size(1280, 900));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
