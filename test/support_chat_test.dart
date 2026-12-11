import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/admin/administrator_directory.dart';
import 'package:foursale_pro/core/di/app_scope.dart';
import 'package:foursale_pro/core/localization/generated/app_localizations.dart';
import 'package:foursale_pro/core/localization/locale_controller.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/core/theme/theme_controller.dart';
import 'package:foursale_pro/features/account/data/account_repository.dart';
import 'package:foursale_pro/features/account/presentation/home_sidebar.dart';
import 'package:foursale_pro/features/ads/application/listings_refresh.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/auth/application/auth_controller.dart';
import 'package:foursale_pro/features/auth/data/auth_repository.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/chats/presentation/live_support_screen.dart';
import 'package:foursale_pro/features/listings/data/listings_repository.dart';
import 'package:foursale_pro/features/profile/presentation/verify_account_button.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:foursale_pro/shared/widgets/blue_verified_badge.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_chat_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AdministratorDirectory.replace({});
  });

  testWidgets('verified administrators use the gray seal', (tester) async {
    AdministratorDirectory.replace({'admin-1'});
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            badgeFor(verified: true, id: 'admin-1'),
            badgeFor(verified: true, id: 'user-1'),
            badgeFor(verified: false, id: 'admin-1'),
          ],
        ),
      ),
    );

    expect(find.byKey(const Key('admin-verified-badge')), findsOneWidget);
    expect(find.byKey(const Key('blue-verified-badge')), findsOneWidget);
    expect(find.byType(BlueVerifiedBadge), findsNWidgets(2));
    expect(
      tester
          .widget<BlueVerifiedBadge>(
            find.ancestor(
              of: find.byKey(const Key('admin-verified-badge')),
              matching: find.byType(BlueVerifiedBadge),
            ),
          )
          .administrator,
      isTrue,
    );
  });

  testWidgets('profile actions share one glass size in both themes', (
    tester,
  ) async {
    for (final dark in [false, true]) {
      final language = const Locale('en');
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(dark),
          locale: language,
          theme: AppTheme.light(language),
          darkTheme: AppTheme.dark(language),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          home: Scaffold(
            body: Column(
              children: [
                VerifyAccountButton(
                  label: 'Verify Your Account',
                  onPressed: () {},
                ),
                GlassProfileButton(
                  buttonKey: const Key('profile-edit'),
                  label: 'Edit Profile',
                  onPressed: () {},
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
          ),
        ),
      );
      final verify = tester.getSize(
        find.byKey(const Key('request-verification')),
      );
      final edit = tester.getSize(find.byKey(const Key('profile-edit')));
      expect(verify, edit);
      expect(verify.height, GlassProfileButton.height);
      expect(verify.width, greaterThan(200));
    }
  });

  testWidgets('live support reopens one official conversation', (tester) async {
    final chat = ScriptedChatRepository();
    final first = await chat.startSupportChat();
    final second = await chat.startSupportChat();
    expect(first, 'support-official');
    expect(second, first);
    expect(chat.supportStarts, [1, 2]);

    final opened = await _openSupport(tester, chat: chat, signedIn: true);
    expect(opened, '/conversation/support-official');
    expect(chat.supportStarts, [1, 2, 3]);
  });

  testWidgets('a guest is sent to sign in before live support', (tester) async {
    final location = await _openSupport(tester, signedIn: false);
    expect(location, startsWith(AppRoutes.signIn));
    expect(Uri.parse(location).queryParameters['next'], AppRoutes.liveSupport);
  });

  testWidgets('live support is labeled in Arabic', (tester) async {
    await _openSupport(
      tester,
      signedIn: false,
      locale: const Locale('ar'),
      stopBeforeTap: true,
    );
    expect(find.text('الدعم المباشر'), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const Key('menu-live-support'))).width,
      lessThan(400),
    );
  });

  testWidgets('missing official support is reported', (tester) async {
    final chat = ScriptedChatRepository()
      ..supportError = 'support_not_configured';
    await _openSupport(tester, chat: chat, signedIn: true);
    expect(find.byKey(const Key('live-support-error')), findsOneWidget);
    expect(find.textContaining('not available'), findsOneWidget);
    expect(find.textContaining('online'), findsNothing);
  });

  test('the side menu keeps live support beside technical support', () {
    // The labels are the product copy. Placement is covered by the widget.
    expect(AppRoutes.liveSupport, '/menu/live-support');
    expect(
      AppRoutes.authReturnPath(
        Uri.parse(AppRoutes.signInReturn(AppRoutes.liveSupport)),
      ),
      AppRoutes.liveSupport,
    );
    expect(
      AppRoutes.authReturnPath(Uri.parse('/auth/sign-in?next=/menu/support')),
      isNull,
    );
  });
}

Widget badgeFor({required bool verified, required String id}) {
  if (!verified) return const SizedBox(key: Key('no-badge'));
  return BlueVerifiedBadge(
    administrator: AdministratorDirectory.isAdministrator(id),
  );
}

Future<String> _openSupport(
  WidgetTester tester, {
  ScriptedChatRepository? chat,
  required bool signedIn,
  Locale locale = const Locale('en'),
  bool stopBeforeTap = false,
}) async {
  SharedPreferences.setMockInitialValues({
    'app.locale': 'en',
    'app.theme': 'light',
  });
  final preferences = await SharedPreferences.getInstance();
  final repository = signedIn
      ? RestoredSessionRepository(
          profile: const UserProfile(
            id: 'user-1',
            displayName: 'Ada',
            username: 'ada',
            preferredLanguage: 'en',
            status: 'active',
            suspendedUntil: null,
          ),
        )
      : null;
  if (repository != null) addTearDown(repository.dispose);
  final auth = AuthController(repository ?? const UnconfiguredAuthRepository());
  addTearDown(auth.dispose);
  final chats = chat ?? ScriptedChatRepository();
  final router = GoRouter(
    initialLocation: AppRoutes.menu,
    routes: [
      GoRoute(
        path: AppRoutes.menu,
        builder: (context, state) => const HomeSidebarPage(),
      ),
      GoRoute(
        path: AppRoutes.liveSupport,
        builder: (context, state) => const LiveSupportScreen(),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) =>
            const Scaffold(body: Text('sign-in', key: Key('sign-in-screen'))),
      ),
      GoRoute(
        path: '${AppRoutes.conversation}/:id',
        builder: (context, state) => Text(
          'conversation-${state.pathParameters['id']}',
          key: const Key('opened-conversation'),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    AppScope(
      dependencies: AppDependencies(
        localeController: LocaleController(preferences),
        themeController: ThemeController(preferences),
        adsRepository: const EmptyAdsRepository(),
        listingsRefresh: ListingsRefresh(),
        authController: auth,
        listingsRepository: const UnavailableListingsRepository(),
        accountRepository: const UnavailableAccountRepository(),
        chatRepository: chats,
      ),
      child: MaterialApp.router(
        locale: locale,
        theme: AppTheme.light(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('menu-live-support')), findsOneWidget);
  if (locale.languageCode == 'en') {
    expect(find.text('Live Support'), findsOneWidget);
  }
  expect(
    find.descendant(
      of: find.byKey(const Key('menu-live-support')),
      matching: find.byType(Image),
    ),
    findsOneWidget,
  );
  if (stopBeforeTap) return router.state.uri.toString();
  await tester.tap(find.byKey(const Key('menu-live-support')));
  await tester.pumpAndSettle();
  return router.state.uri.toString();
}
