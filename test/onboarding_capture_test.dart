import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/localization/locale_controller.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/onboarding/presentation/onboarding_screen.dart';

/// Writes onboarding stills for the premium redesign report.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final outRoot = Directory(
    '${Platform.environment['HOME']}/Library/Application Support/Cursor/AgentStores/cursor_agent_stores/bc-da4ae98a-1e16-4ca5-914a-95365599469c/files/media/onboarding-premium',
  );

  Future<void> captureLocaleTheme({
    required WidgetTester tester,
    required Locale locale,
    required ThemeMode themeMode,
    required String folder,
  }) async {
    tester.view.physicalSize = const Size(430, 932) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const captureKey = ValueKey('onboarding-capture-root');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(locale),
        darkTheme: AppTheme.dark(locale),
        themeMode: themeMode,
        locale: locale,
        supportedLocales: LocaleController.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const RepaintBoundary(
          key: captureKey,
          child: OnboardingScreen(),
        ),
      ),
    );
    await tester.pump();
    // Allow asset decode before first snapshot.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    final dir = Directory('${outRoot.path}/$folder')
      ..createSync(recursive: true);

    for (var page = 0; page < 4; page++) {
      await tester.pump(const Duration(milliseconds: 16));
      final bytes = await tester.runAsync(() async {
        final boundary =
            tester.renderObject(find.byKey(captureKey))
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        return data!.buffer.asUint8List();
      });
      expect(bytes, isNotNull);
      File('${dir.path}/page-$page.png').writeAsBytesSync(bytes!);
      if (page == 3) break;
      await tester.ensureVisible(find.byKey(const Key('onboarding-next')));
      await tester.tap(find.byKey(const Key('onboarding-next')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }
  }

  testWidgets('capture EN light onboarding pages', (tester) async {
    await captureLocaleTheme(
      tester: tester,
      locale: const Locale('en'),
      themeMode: ThemeMode.light,
      folder: 'en/light',
    );
  });

  testWidgets('capture EN dark onboarding pages', (tester) async {
    await captureLocaleTheme(
      tester: tester,
      locale: const Locale('en'),
      themeMode: ThemeMode.dark,
      folder: 'en/dark',
    );
  });

  testWidgets('capture AR light onboarding pages', (tester) async {
    await captureLocaleTheme(
      tester: tester,
      locale: const Locale('ar'),
      themeMode: ThemeMode.light,
      folder: 'ar/light',
    );
  });

  testWidgets('capture AR dark onboarding pages', (tester) async {
    await captureLocaleTheme(
      tester: tester,
      locale: const Locale('ar'),
      themeMode: ThemeMode.dark,
      folder: 'ar/dark',
    );
  });
}
