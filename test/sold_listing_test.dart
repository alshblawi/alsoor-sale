import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/ads/presentation/widgets/ad_card.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';

void main() {
  testWidgets('a sold listing card shows the red ribbon', (tester) async {
    final ad = Ad(
      id: 'sold-1',
      title: 'Lamp',
      price: 10,
      currency: 'KWD',
      cityEn: 'Kuwait',
      cityAr: 'الكويت',
      category: AdCategory.gifts,
      createdAt: DateTime.utc(2026, 5, 1),
      sold: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: AdCard(ad: ad)),
      ),
    );

    expect(find.byKey(const Key('sold-ribbon')), findsOneWidget);
    expect(find.text('تم البيع'), findsOneWidget);
  });

  testWidgets('an active listing card has no sold ribbon', (tester) async {
    final ad = Ad(
      id: 'live-1',
      title: 'Lamp',
      price: 10,
      currency: 'KWD',
      cityEn: 'Kuwait',
      cityAr: 'الكويت',
      category: AdCategory.gifts,
      createdAt: DateTime.utc(2026, 5, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: AdCard(ad: ad)),
      ),
    );

    expect(find.byKey(const Key('sold-ribbon')), findsNothing);
  });
}
