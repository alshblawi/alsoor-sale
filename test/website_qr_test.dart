import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/constants/app_constants.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/account/presentation/website_qr_card.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'helpers/pump_app.dart';

void main() {
  test('the QR matrix is the code for https://alsoor.shop', () {
    expect(AppConstants.websiteUrl, 'https://alsoor.shop');
    final code = QrImage(
      QrCode.fromData(
        data: AppConstants.websiteUrl,
        errorCorrectLevel: QrErrorCorrectLevel.H,
      ),
    );
    final other = QrImage(
      QrCode.fromData(
        data: 'https://example.com',
        errorCorrectLevel: QrErrorCorrectLevel.H,
      ),
    );
    expect(code.moduleCount, greaterThanOrEqualTo(21));
    expect(_same(code, other), isFalse);
    expect(
      _same(
        code,
        QrImage(
          QrCode.fromData(
            data: 'https://alsoor.shop',
            errorCorrectLevel: QrErrorCorrectLevel.H,
          ),
        ),
      ),
      isTrue,
    );
  });

  testWidgets('the QR card shows the address and a quiet zone', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(const Locale('en')),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: WebsiteQrCard()),
      ),
    );
    await tester.pump();

    final code = tester.widget<QrImageView>(
      find.byKey(const Key('website-qr')),
    );
    expect(code.semanticsLabel, 'https://alsoor.shop');
    expect(code.errorCorrectionLevel, QrErrorCorrectLevel.H);
    expect(code.backgroundColor, Colors.white);
    expect(code.padding.horizontal, greaterThanOrEqualTo(32));
    expect(find.text('https://alsoor.shop'), findsOneWidget);
    expect(find.byKey(const Key('website-qr-save')), findsOneWidget);
    expect(find.byKey(const Key('website-qr-share')), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byKey(const Key('website-qr')))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('the app QR page and the website sidebar use the same address', (
    tester,
  ) async {
    await pumpApp(tester, initialLocation: AppRoutes.webQr);
    expect(find.text('https://alsoor.shop'), findsOneWidget);
    expect(
      tester
          .widget<QrImageView>(find.byKey(const Key('website-qr')))
          .semanticsLabel,
      AppConstants.websiteUrl,
    );

    await pumpApp(
      tester,
      website: true,
      size: const Size(1100, 800),
      preferences: const {'app.locale': 'ar'},
    );
    expect(find.byKey(const Key('website-footer-qr')), findsNothing);
    await tester.tap(find.byKey(const Key('website-menu')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('website-drawer-${AppRoutes.webQr}')),
    );
    await tester.pumpAndSettle();
    expect(find.text('https://alsoor.shop'), findsWidgets);
    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('website-qr-address'))),
      ),
      TextDirection.rtl,
    );
  });
}

bool _same(QrImage a, QrImage b) {
  if (a.moduleCount != b.moduleCount) return false;
  for (var row = 0; row < a.moduleCount; row++) {
    for (var col = 0; col < a.moduleCount; col++) {
      if (a.isDark(row, col) != b.isDark(row, col)) return false;
    }
  }
  return true;
}
