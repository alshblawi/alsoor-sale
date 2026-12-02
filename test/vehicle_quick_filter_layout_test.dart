import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/di/app_scope.dart';
import 'package:foursale_pro/core/localization/generated/app_localizations.dart';
import 'package:foursale_pro/core/localization/locale_controller.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/core/theme/theme_controller.dart';
import 'package:foursale_pro/features/account/data/account_repository.dart';
import 'package:foursale_pro/features/ads/application/listings_refresh.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/auth/application/auth_controller.dart';
import 'package:foursale_pro/features/auth/data/auth_repository.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/presentation/category_ads_screen.dart';
import 'package:foursale_pro/features/categories/presentation/vehicle_quick_filters.dart';
import 'package:foursale_pro/features/listings/data/listings_repository.dart';
import 'package:foursale_pro/features/listings/domain/catalog_fields.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/scripted_chat_repository.dart';

void main() {
  const longEnglish = BrowseCriteria(
    equals: {'make': 'toyota', 'model': 'land-cruiser', 'year': '2020'},
  );

  testWidgets('brand, model, and year fit together on a Pro Max phone', (
    tester,
  ) async {
    const size = Size(440, 956);
    await _pump(
      tester,
      size: size,
      locale: const Locale('ar'),
      textScale: 1,
      value: BrowseCriteria.empty,
    );
    final brand = tester.getRect(find.byKey(const Key('vehicle-quick-make')));
    final model = tester.getRect(find.byKey(const Key('vehicle-quick-model')));
    final year = tester.getRect(find.byKey(const Key('vehicle-quick-year')));
    for (final rect in [brand, model, year]) {
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(size.width));
    }
    expect(brand.width, lessThan(140));
    expect(model.width, lessThan(140));
    expect(year.width, lessThan(180));
    expect(tester.getRect(find.byIcon(Icons.arrow_drop_down).at(0)).width, greaterThan(0));
    expect(tester.takeException(), isNull);

    await _pump(
      tester,
      size: size,
      locale: const Locale('en'),
      textScale: 1,
      value: longEnglish,
    );
    expect(find.textContaining('Land Cruiser'), findsOneWidget);
    final selected = tester.getRect(find.byKey(const Key('vehicle-quick-model')));
    expect(selected.width, lessThanOrEqualTo(132));
    expect(find.byIcon(Icons.arrow_drop_down), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('used-car filters stay inside a large phone without overflow', (
    tester,
  ) async {
    await _pump(
      tester,
      size: const Size(440, 956),
      locale: const Locale('ar'),
      textScale: 1,
      value: longEnglish,
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('vehicle-quick-model')), findsOneWidget);
    expect(find.textContaining('OVERFLOWED'), findsNothing);
  });

  testWidgets('long Arabic and English labels fit a small phone and large text', (
    tester,
  ) async {
    for (final locale in const [Locale('ar'), Locale('en')]) {
      for (final scale in const [1.0, 2.0]) {
        await _pump(
          tester,
          size: const Size(320, 568),
          locale: locale,
          textScale: scale,
          value: longEnglish,
        );
        expect(tester.takeException(), isNull);
        final model = tester.getRect(find.byKey(const Key('vehicle-quick-model')));
        expect(model.left, greaterThanOrEqualTo(0));
        expect(model.right, lessThanOrEqualTo(320));
      }
    }
  });

  testWidgets('the brand menu opens and a choice can be selected', (
    tester,
  ) async {
    BrowseCriteria? selected;
    await _pump(
      tester,
      size: const Size(390, 844),
      locale: const Locale('en'),
      textScale: 1,
      value: BrowseCriteria.empty,
      onChanged: (value) => selected = value,
    );
    await tester.tap(find.byKey(const Key('vehicle-quick-make')));
    await tester.pumpAndSettle();
    expect(find.text('Brand: Toyota'), findsNothing);
    expect(find.text('Toyota'), findsWidgets);
    _expectMenuInside(tester, const Size(390, 844));
    await tester.tap(find.text('Toyota').last);
    await tester.pumpAndSettle();
    expect(selected?.equals['make'], 'toyota');
    expect(find.textContaining('Brand:'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('menus show names only and stay on screen in Arabic and English', (
    tester,
  ) async {
    for (final locale in const [Locale('ar'), Locale('en')]) {
      const size = Size(900, 500);
      await _pump(
        tester,
        size: size,
        locale: locale,
        textScale: 1.4,
        value: BrowseCriteria.empty,
        alignEnd: true,
      );
      await tester.tap(find.byKey(const Key('vehicle-quick-make')));
      await tester.pumpAndSettle();
      expect(find.textContaining(locale.languageCode == 'ar' ? 'الماركة:' : 'Brand:'), findsNothing);
      expect(find.text(locale.languageCode == 'ar' ? 'تويوتا' : 'Toyota'), findsOneWidget);
      _expectMenuInside(tester, size);
      await tester.tap(find.byKey(const Key('vehicle-quick-make')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('vehicle-quick-year')));
      await tester.pumpAndSettle();
      expect(find.text('2027'), findsOneWidget);
      expect(find.textContaining(locale.languageCode == 'ar' ? 'سنة الصنع:' : 'Year:'), findsNothing);
      _expectMenuInside(tester, size);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('category feeds keep quick filters and drop the old filter button', (
    tester,
  ) async {
    await _pumpCategory(tester, AdCategory.vehicles.slug, 'vehicles-used-cars');
    expect(find.byKey(const Key('open-filters')), findsNothing);
    expect(find.byKey(const Key('category-sort')), findsOneWidget);
    expect(find.byKey(const Key('vehicle-quick-filters')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await _pumpCategory(tester, AdCategory.electronics.slug, 'electronics-laptops');
    expect(find.byKey(const Key('open-filters')), findsNothing);
    expect(find.byKey(const Key('category-quick-filters')), findsOneWidget);
    expect(find.byKey(const Key('category-sort')), findsOneWidget);
    expect(find.byKey(const Key('vehicle-quick-filters')), findsNothing);
  });
}

void _expectMenuInside(WidgetTester tester, Size size) {
  final menu = tester.getRect(find.byKey(const Key('vehicle-quick-menu')));
  expect(menu.left, greaterThanOrEqualTo(0));
  expect(menu.top, greaterThanOrEqualTo(0));
  expect(menu.right, lessThanOrEqualTo(size.width + 0.1));
  expect(menu.bottom, lessThanOrEqualTo(size.height + 0.1));
}

Future<void> _pump(
  WidgetTester tester, {
  required Size size,
  required Locale locale,
  required double textScale,
  required BrowseCriteria value,
  ValueChanged<BrowseCriteria>? onChanged,
  bool alignEnd = false,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final filters = VehicleQuickFilters(
    key: ValueKey('${locale.languageCode}-$alignEnd'),
    slug: 'vehicles-used-cars',
    value: value,
    onChanged: onChanged ?? (_) {},
  );
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: alignEnd ? Align(alignment: Alignment.bottomCenter, child: filters) : filters,
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _pumpCategory(
  WidgetTester tester,
  String slug,
  String? subcategory,
) async {
  SharedPreferences.setMockInitialValues({'app.locale': 'ar', 'app.theme': 'light'});
  final preferences = await SharedPreferences.getInstance();
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    AppScope(
      dependencies: AppDependencies(
        localeController: LocaleController(preferences),
        themeController: ThemeController(preferences),
        adsRepository: const EmptyAdsRepository(),
        listingsRefresh: ListingsRefresh(),
        authController: AuthController(const UnconfiguredAuthRepository()),
        listingsRepository: const UnavailableListingsRepository(),
        accountRepository: const UnavailableAccountRepository(),
        chatRepository: ScriptedChatRepository(),
      ),
      child: MaterialApp(
        locale: const Locale('ar'),
        theme: AppTheme.light(const Locale('ar')),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CategoryAdsScreen(slug: slug, subcategorySlug: subcategory),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}
