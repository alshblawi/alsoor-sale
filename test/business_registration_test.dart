import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/generated/app_localizations.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/account/presentation/whatsapp_contact.dart';
import 'package:foursale_pro/features/car_businesses/domain/business_registration.dart';
import 'package:foursale_pro/features/car_businesses/domain/car_business.dart';
import 'package:foursale_pro/features/car_businesses/presentation/business_registration_screen.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('a registration draft uses the visible number and rejects a UUID', () {
    expect(
      businessRegistrationDraft(userNumber: '4', request: 'رقم المستخدم'),
      'رقم المستخدم 4',
    );
    expect(
      businessRegistrationDraft(
        userNumber: '199bb033-a892-4dd0-914c-241669d9723c',
        request: 'رقم المستخدم',
      ),
      isNull,
    );
    expect(businessRegistrationDraft(userNumber: null, request: 'رقم'), isNull);
  });

  testWidgets('each registration page keeps its title and contact actions', (
    tester,
  ) async {
    final opened = <Uri>[];
    AlsoorWhatsApp.debugLaunch = (uri) async {
      opened.add(uri);
      return true;
    };
    addTearDown(() => AlsoorWhatsApp.debugLaunch = null);
    final router = GoRouter(
      initialLocation: AppRoutes.addDealership,
      routes: [
        GoRoute(
          path: AppRoutes.addDealership,
          builder: (context, state) => const BusinessRegistrationScreen(
            kind: CarBusinessKind.dealership,
            signedIn: true,
            userNumber: '4',
          ),
        ),
        GoRoute(
          path: AppRoutes.addAgency,
          builder: (context, state) => const BusinessRegistrationScreen(
            kind: CarBusinessKind.agency,
            signedIn: false,
          ),
        ),
        GoRoute(
          path: AppRoutes.addRentalOffice,
          builder: (context, state) => const BusinessRegistrationScreen(
            kind: CarBusinessKind.rental,
            signedIn: true,
            userNumber: '9',
          ),
        ),
        GoRoute(
          path: AppRoutes.liveSupport,
          builder: (context, state) => const Scaffold(body: Text('live-support-open')),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(
        locale: const Locale('ar'),
        theme: AppTheme.light(const Locale('ar')),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('إضافة مكتب سيارات'), findsWidgets);
    expect(find.textContaining('افتح مكتب سيارات خاص فيك'), findsOneWidget);
    await tester.tap(find.byKey(const Key('business-registration-whatsapp')));
    await tester.pump();
    expect(opened.single.queryParameters['phone'], '96569663320');
    expect(opened.single.queryParameters['text'], contains('4'));
    expect(opened.single.queryParameters['text'], isNot(contains('199bb033')));
    await tester.tap(find.byKey(const Key('business-registration-live-support')));
    await tester.pumpAndSettle();
    expect(find.text('live-support-open'), findsOneWidget);
    router.go(AppRoutes.addAgency);
    await tester.pumpAndSettle();
    expect(find.text('إضافة وكالة سيارات'), findsWidgets);
    expect(find.byKey(const Key('business-registration-signed-out')), findsOneWidget);
    router.go(AppRoutes.addRentalOffice);
    await tester.pumpAndSettle();
    expect(find.text('إضافة مكتب تأجير سيارات'), findsWidgets);
  });
}
