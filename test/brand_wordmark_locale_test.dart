import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/shared/widgets/brand_wordmark.dart';

void main() {
  Future<void> pumpLocale(WidgetTester tester, Locale locale) {
    return tester.pumpWidget(
      MaterialApp(
        locale: locale,
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: Center(child: BrandWordmark(fontSize: 24))),
      ),
    );
  }

  testWidgets('sidebar brand is Arabic-only when locale is ar', (tester) async {
    await pumpLocale(tester, const Locale('ar'));
    await tester.pump();
    expect(find.text('السور سيل'), findsOneWidget);
    expect(find.text('ALSOOR SALE'), findsNothing);
    expect(find.textContaining('ALSOOR |'), findsNothing);
  });

  testWidgets('sidebar brand is English-only when locale is en', (tester) async {
    await pumpLocale(tester, const Locale('en'));
    await tester.pump();
    expect(find.text('ALSOOR SALE'), findsOneWidget);
    expect(find.text('السور سيل'), findsNothing);
  });
}
