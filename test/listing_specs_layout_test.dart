import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/ads/domain/listing_specs.dart';
import 'package:foursale_pro/features/ads/presentation/listing_specs_section.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';

void main() {
  Future<void> pumpSpecs(
    WidgetTester tester, {
    required Ad ad,
    Locale locale = const Locale('en'),
  }) {
    return tester.pumpWidget(
      MaterialApp(
        locale: locale,
        theme: AppTheme.light(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(width: 360, child: ListingSpecsSection(ad: ad)),
        ),
      ),
    );
  }

  testWidgets('every spec value sits directly under its label', (tester) async {
    final ad = Ad(
      id: 'ad-1',
      title: 'Camry',
      price: 2500,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.vehicles,
      createdAt: DateTime.utc(2026, 1, 1),
      specs: const [
        ListingSpec(
          key: 'make',
          labelEn: 'Make',
          labelAr: 'الشركة',
          valueEn: 'Toyota',
          valueAr: 'تويوتا',
          sortOrder: 1,
          group: 'overview',
        ),
        ListingSpec(
          key: 'mileage_km',
          labelEn: 'Mileage',
          labelAr: 'المسافة',
          valueEn: '12,000 mi',
          valueAr: '12,000 ميل',
          sortOrder: 2,
          group: 'overview',
        ),
        ListingSpec(
          key: 'body_condition',
          labelEn: 'Body condition',
          labelAr: 'حالة الهيكل',
          valueEn: 'Excellent long description that should wrap cleanly',
          valueAr: 'ممتازة مع وصف طويل يجب أن يلتف بشكل نظيف دون قص',
          sortOrder: 3,
          group: 'details',
        ),
      ],
    );

    await pumpSpecs(tester, ad: ad);

    final labels = find.byKey(const Key('listing-spec-label'));
    final values = find.byKey(const Key('listing-spec-value'));
    expect(labels, findsNWidgets(3));
    expect(values, findsNWidgets(3));

    for (var index = 0; index < 3; index++) {
      final labelRect = tester.getRect(labels.at(index));
      final valueRect = tester.getRect(values.at(index));
      expect(valueRect.top, greaterThanOrEqualTo(labelRect.bottom - 0.5));
      expect(valueRect.left, closeTo(labelRect.left, 0.5));
      expect(valueRect.right, lessThanOrEqualTo(360));
    }
    expect(find.text('12,000 mi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic specs keep RTL stacking under each label', (tester) async {
    final ad = Ad(
      id: 'ad-2',
      title: 'سيارة',
      price: 2500,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.vehicles,
      createdAt: DateTime.utc(2026, 1, 1),
      specs: const [
        ListingSpec(
          key: 'mileage_km',
          labelEn: 'Mileage',
          labelAr: 'عداد المسافات',
          valueEn: '45,000 km',
          valueAr: '45,000 كم',
          sortOrder: 1,
          group: 'overview',
        ),
      ],
    );

    await pumpSpecs(tester, ad: ad, locale: const Locale('ar'));

    expect(find.text('عداد المسافات'), findsOneWidget);
    expect(find.text('45,000 كم'), findsOneWidget);
    final labelRect = tester.getRect(find.byKey(const Key('listing-spec-label')));
    final valueRect = tester.getRect(find.byKey(const Key('listing-spec-value')));
    expect(valueRect.top, greaterThanOrEqualTo(labelRect.bottom - 0.5));
    // In RTL, the LTR number/unit run sits on the start (right) edge.
    expect(valueRect.right, closeTo(labelRect.right, 1.0));
    expect(
      tester.widget<Text>(find.byKey(const Key('listing-spec-value'))).textDirection,
      TextDirection.ltr,
    );
  });
}
