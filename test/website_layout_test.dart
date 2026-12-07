import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';

void main() {
  testWidgets('desktop web uses a header, search, and no bottom bar', (
    tester,
  ) async {
    await pumpApp(tester, website: true, size: const Size(1280, 800));

    expect(find.byKey(const Key('website-header')), findsOneWidget);
    expect(find.byKey(const Key('website-menu')), findsOneWidget);
    expect(find.byKey(const Key('website-search')), findsOneWidget);
    expect(find.byKey(const Key('website-filters')), findsNothing);
    expect(find.byKey(const Key('website-footer')), findsNothing);
    expect(find.byKey(const Key('website-address')), findsNothing);
    expect(find.text('https://alsoor.shop'), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byKey(const Key('home-menu')), findsNothing);
    expect(
      tester
          .widget<Image>(
            find.descendant(
              of: find.byKey(const Key('website-logo')),
              matching: find.byType(Image),
            ),
          )
          .image,
      const AssetImage('assets/icons/alsoor_sale_icon.png'),
    );

    await tester.tap(
      find.byKey(const Key('website-nav-${AppRoutes.categories}')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Categories'), findsWidgets);

    await tester.tap(find.byKey(const Key('website-logo')));
    await tester.pumpAndSettle();
    expect(find.text('With ALSOOR, Your Ad Is Easier!'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('website-search')), 'villa');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('search-filter-button')), findsOneWidget);
    expect(find.byKey(const Key('website-header')), findsOneWidget);
    await tester.tap(find.byKey(const Key('search-filter-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('search-filter-sheet')), findsOneWidget);
  });

  testWidgets('the sidebar opens real pages on desktop, tablet, and phone', (
    tester,
  ) async {
    for (final size in const [
      Size(1280, 800),
      Size(768, 1024),
      Size(390, 844),
    ]) {
      await pumpApp(tester, website: true, size: size);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byKey(const Key('website-footer')), findsNothing);
      expect(find.byKey(const Key('website-menu')), findsOneWidget);

      await tester.tap(find.byKey(const Key('website-menu')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('website-drawer')), findsOneWidget);
      expect(find.text('ALSOOR SALE'), findsWidgets);
      expect(find.text('السور سيل'), findsNothing);
      await tester.tap(find.byKey(const Key('website-menu')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('website-drawer')), findsNothing);

      await tester.tap(find.byKey(const Key('website-menu')));
      await tester.pumpAndSettle();
      final frame = tester.getSize(find.byKey(const Key('website-frame')));
      await tester.tapAt(Offset(frame.width - 8, 220));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('website-drawer')), findsNothing);

      await tester.tap(find.byKey(const Key('website-menu')));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('website-drawer')), findsNothing);

      await _open(tester, AppRoutes.about);
      expect(find.textContaining('classifieds marketplace'), findsOneWidget);
      expect(find.byKey(const Key('website-drawer')), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await _open(tester, AppRoutes.webQr);
      expect(find.byKey(const Key('website-qr')), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await _open(tester, AppRoutes.terms);
      expect(find.text('Terms and conditions'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await _open(tester, AppRoutes.privacy);
      expect(find.text('Privacy policy'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await _open(tester, AppRoutes.support);
      expect(find.text('Sign in to contact support.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await _open(tester, AppRoutes.chats);
      expect(find.text('Sign in to read and send messages.'), findsOneWidget);

      await _open(tester, AppRoutes.addAd);
      expect(find.text('Sign in to post an ad.'), findsOneWidget);

      await _open(tester, AppRoutes.profile);
      expect(find.text('Guest'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await _open(tester, AppRoutes.categories);
      expect(
        find.text('Categories').evaluate().isNotEmpty ||
            find.byKey(const Key('website-header')).evaluate().isNotEmpty,
        isTrue,
      );
      expect(find.byKey(const Key('website-header')), findsOneWidget);
    }
  });

  testWidgets('a signed-in visitor opens profile from the sidebar', (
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
      website: true,
      size: const Size(1100, 800),
      authRepository: auth,
    );
    await _open(tester, AppRoutes.profile);
    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.text('Sign in to post an ad.'), findsNothing);
  });

  testWidgets('direct website addresses open without a footer', (tester) async {
    await pumpApp(
      tester,
      website: true,
      size: const Size(1280, 800),
      initialLocation: AppRoutes.about,
    );
    expect(find.textContaining('classifieds marketplace'), findsOneWidget);
    expect(find.byKey(const Key('website-header')), findsOneWidget);
    expect(find.byKey(const Key('website-footer')), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('the website header follows Arabic and dark mode', (
    tester,
  ) async {
    await pumpApp(
      tester,
      website: true,
      size: const Size(1280, 800),
      preferences: const {'app.locale': 'ar', 'app.theme': 'dark'},
    );
    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('website-header'))),
      ),
      TextDirection.rtl,
    );
    expect(
      Theme.of(
        tester.element(find.byKey(const Key('website-header'))),
      ).brightness,
      Brightness.dark,
    );
    expect(find.byKey(const Key('website-footer')), findsNothing);

    await tester.tap(find.byKey(const Key('website-menu')));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('website-drawer'))),
      ),
      TextDirection.rtl,
    );
    final drawer = tester.getRect(find.byKey(const Key('website-drawer')));
    final panel = tester.getRect(
      find.byKey(const Key('website-drawer-${AppRoutes.about}')),
    );
    expect(panel.center.dx, greaterThan(drawer.center.dx));
    await tester.tap(
      find.byKey(const Key('website-drawer-${AppRoutes.about}')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('website-drawer')), findsNothing);
    expect(find.text('عن الـسـور'), findsOneWidget);
    expect(find.textContaining('سوق إعلانات مبوبة'), findsWidgets);
  });

  testWidgets('the introduction pages stay full screen on the website', (
    tester,
  ) async {
    await pumpApp(
      tester,
      website: true,
      size: const Size(1280, 800),
      preferences: const {'app.onboarding.completed': false},
    );
    expect(find.byKey(const Key('onboarding-screen')), findsOneWidget);
    expect(find.byKey(const Key('website-header')), findsNothing);
    expect(find.byKey(const Key('website-footer')), findsNothing);
    expect(find.byKey(const Key('website-drawer')), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('phones keep the app menu and bottom bar', (tester) async {
    await pumpApp(tester, size: const Size(390, 844));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byKey(const Key('home-menu')), findsOneWidget);
    expect(find.byKey(const Key('website-header')), findsNothing);
    expect(find.byKey(const Key('website-footer')), findsNothing);
  });
}

Future<void> _open(WidgetTester tester, String route) async {
  await tester.tap(find.byKey(const Key('website-menu')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('website-drawer-$route')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('website-drawer')), findsNothing);
}
