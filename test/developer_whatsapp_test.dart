import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/account/presentation/tiktok_contact.dart';
import 'package:foursale_pro/features/account/presentation/whatsapp_contact.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:foursale_pro/shared/widgets/instagram_link.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_account_repository.dart';
import 'helpers/scripted_auth_repository.dart';

void main() {
  tearDown(() {
    AlsoorWhatsApp.debugLaunch = null;
    AlsoorTikTok.debugLaunch = null;
  });

  test(
    'WhatsApp opens the app chat, then the browser, without a message',
    () async {
      final opened = <Uri>[];
      AlsoorWhatsApp.debugLaunch = (uri) async {
        opened.add(uri);
        return uri == AlsoorWhatsApp.appUri;
      };

      expect(await AlsoorWhatsApp.open(), isTrue);
      expect(opened, [AlsoorWhatsApp.appUri]);
      expect(
        AlsoorWhatsApp.appUri.queryParameters.containsKey('text'),
        isFalse,
      );
      expect(AlsoorWhatsApp.webUri, Uri.parse('https://wa.me/96569663320'));

      opened.clear();
      AlsoorWhatsApp.debugLaunch = (uri) async {
        opened.add(uri);
        return uri == AlsoorWhatsApp.webUri;
      };
      expect(await AlsoorWhatsApp.open(), isTrue);
      expect(opened, [AlsoorWhatsApp.appUri, AlsoorWhatsApp.webUri]);

      AlsoorWhatsApp.debugLaunch = (uri) async => false;
      expect(await AlsoorWhatsApp.open(), isFalse);
    },
  );

  testWidgets('WhatsApp sits under Instagram and is labeled Contact us', (
    tester,
  ) async {
    final opened = <Uri>[];
    AlsoorWhatsApp.debugLaunch = (uri) async {
      opened.add(uri);
      return false;
    };
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar'},
      initialLocation: AppRoutes.profile,
    );
    await tester.pumpAndSettle();

    expect(find.text('واتساب'), findsNothing);
    expect(find.text('تواصل معنا'), findsOneWidget);
    expect(find.text('+965 69663320'), findsNothing);
    expect(find.textContaining('69663320'), findsNothing);
    expect(find.byKey(const Key('settings-whatsapp-number')), findsNothing);
    expect(find.text('تابعنا على TikTok'), findsOneWidget);
    expect(find.textContaining('forsale.app'), findsNothing);
    final instagram = tester.getTopLeft(
      find.byKey(const Key('instagram-link')),
    );
    final whatsapp = tester.getTopLeft(
      find.byKey(const Key('settings-whatsapp')),
    );
    final tiktok = tester.getTopLeft(find.byKey(const Key('settings-tiktok')));
    expect(whatsapp.dy, greaterThan(instagram.dy));
    expect(tiktok.dy, greaterThan(whatsapp.dy));
    final tiktokIcon = tester.widget<FaIcon>(
      find.descendant(
        of: find.byKey(const Key('settings-tiktok')),
        matching: find.byType(FaIcon),
      ),
    );
    expect(tiktokIcon.icon, FontAwesomeIcons.tiktok);
    final whatsappIcon = tester.widget<FaIcon>(
      find.descendant(
        of: find.byKey(const Key('settings-whatsapp')),
        matching: find.byType(FaIcon),
      ),
    );
    expect(whatsappIcon.icon, FontAwesomeIcons.whatsapp);
    expect(whatsappIcon.color, const Color(0xFF25D366));
    await tester.tap(find.byKey(const Key('settings-whatsapp')));
    await tester.pump();
    expect(opened, [AlsoorWhatsApp.appUri, AlsoorWhatsApp.webUri]);
    expect(find.text('تعذر فتح واتساب.'), findsOneWidget);

    await pumpApp(tester, initialLocation: AppRoutes.menuSettings);
    expect(find.text('واتساب'), findsNothing);
    expect(find.text('WhatsApp'), findsNothing);
    expect(find.byKey(const Key('watermark-size')), findsNothing);
    expect(find.text('System'), findsNothing);
  });

  testWidgets('TikTok opens the profile, then the browser, without an action', (
    tester,
  ) async {
    final opened = <Uri>[];
    AlsoorTikTok.debugLaunch = (uri) async {
      opened.add(uri);
      return uri == AlsoorTikTok.appUri;
    };
    expect(await AlsoorTikTok.open(), isTrue);
    expect(opened, [AlsoorTikTok.appUri]);
    expect(
      AlsoorTikTok.webUri,
      Uri.parse('https://www.tiktok.com/@alsoorsale'),
    );
    expect(alsoorInstagramUrl, 'https://www.instagram.com/alsoorsale/');

    opened.clear();
    AlsoorTikTok.debugLaunch = (uri) async {
      opened.add(uri);
      return uri == AlsoorTikTok.webUri;
    };
    expect(await AlsoorTikTok.open(), isTrue);
    expect(opened, [AlsoorTikTok.appUri, AlsoorTikTok.webUri]);

    AlsoorTikTok.debugLaunch = (uri) async => false;
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar'},
      initialLocation: AppRoutes.profile,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-tiktok')));
    await tester.pump();
    expect(find.text('تعذر فتح TikTok.'), findsOneWidget);
    expect(find.textContaining('forsale.app'), findsNothing);
  });

  testWidgets('a signed-in profile keeps TikTok under WhatsApp', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'فريد',
        username: 'fareed',
        preferredLanguage: 'ar',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar'},
      authRepository: auth,
      accountRepository: ScriptedAccountRepository(),
      initialLocation: AppRoutes.profile,
    );
    await tester.pumpAndSettle();

    final whatsapp = tester.getTopLeft(
      find.byKey(const Key('settings-whatsapp')),
    );
    final tiktok = tester.getTopLeft(find.byKey(const Key('settings-tiktok')));
    final blocked = tester.getTopLeft(
      find.byKey(const Key('profile-row-blocked')),
    );
    final settings = tester.getTopLeft(
      find.byKey(const Key('profile-row-settings')),
    );
    expect(tiktok.dy, greaterThan(whatsapp.dy));
    expect(blocked.dy, greaterThan(tiktok.dy));
    expect(settings.dy, greaterThan(blocked.dy));
    expect(find.text('+965 69663320'), findsNothing);
    expect(find.text('تابعنا على TikTok'), findsOneWidget);
  });

  testWidgets('the menu no longer opens an about-the-developer page', (
    tester,
  ) async {
    await pumpApp(tester, initialLocation: AppRoutes.menu);
    expect(find.text('About us'), findsOneWidget);
    expect(find.text('About the developer'), findsNothing);
    expect(find.byKey(const Key('menu-developer')), findsNothing);
    expect(find.text('Privacy policy'), findsOneWidget);
    expect(find.text('Technical support'), findsOneWidget);
  });
}
