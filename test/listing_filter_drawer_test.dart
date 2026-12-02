import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/categories/presentation/listing_filter_drawer.dart';
import 'package:foursale_pro/features/listings/domain/catalog_fields.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';

void main() {
  testWidgets('the drawer keeps a draft until apply and discards on close', (
    tester,
  ) async {
    await tester.pumpWidget(
      const _FilterHost(locale: Locale('en'), themeMode: ThemeMode.light),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('filter-make')), findsNothing);
    expect(find.text('none'), findsOneWidget);

    await tester.tap(find.byKey(const Key('open-filters')));
    await tester.pumpAndSettle();
    expect(find.text('Filter Listings'), findsOneWidget);
    expect(find.text('Manufacturer'), findsOneWidget);
    expect(find.text('Mileage'), findsOneWidget);

    await tester.tap(find.byKey(const Key('filter-condition')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-option-used')));
    await tester.pumpAndSettle();
    expect(find.text('loads-0'), findsOneWidget);

    await tester.tap(find.byKey(const Key('close-filters')));
    await tester.pumpAndSettle();
    expect(find.text('none'), findsOneWidget);
    expect(find.text('Filter Listings'), findsNothing);

    await tester.tap(find.byKey(const Key('open-filters')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-condition')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-option-used')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('apply-filters')));
    await tester.pumpAndSettle();
    expect(find.text('used'), findsOneWidget);
    expect(find.text('loads-1'), findsOneWidget);
    expect(find.byKey(const Key('filters-active-indicator')), findsOneWidget);
    expect(find.text('Filter Listings'), findsNothing);
  });

  testWidgets('reset clears applied filters and closes the drawer', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const _FilterHost(
        locale: Locale('ar'),
        themeMode: ThemeMode.dark,
        initial: BrowseCriteria(condition: 'scrap'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('scrap'), findsOneWidget);
    await tester.tap(find.byKey(const Key('open-filters')));
    await tester.pumpAndSettle();
    expect(find.text('تصفية الإعلانات'), findsOneWidget);
    expect(find.text('سكراب'), findsOneWidget);
    expect(find.text('الشركة المصنعة'), findsOneWidget);
    expect(find.text('new'), findsNothing);
    final drawer = tester.getRect(
      find.byKey(const Key('listing-filter-drawer')),
    );
    expect(drawer.right, closeTo(400, 1));
    expect(drawer.left, greaterThan(20));
    await tester.tap(find.byKey(const Key('reset-filters')));
    await tester.pumpAndSettle();
    expect(find.text('none'), findsOneWidget);
    expect(find.text('loads-1'), findsOneWidget);
    expect(find.text('تصفية الإعلانات'), findsNothing);
  });

  testWidgets('English drawer opens from the left', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const _FilterHost(locale: Locale('en'), themeMode: ThemeMode.light),
    );
    await tester.tap(find.byKey(const Key('open-filters')));
    await tester.pumpAndSettle();
    final drawer = tester.getRect(
      find.byKey(const Key('listing-filter-drawer')),
    );
    expect(drawer.left, closeTo(0, 1));
    expect(drawer.width, greaterThan(300));
    expect(drawer.width, lessThan(400));
    expect(tester.takeException(), isNull);
  });

  testWidgets('electronics omits vehicle fields and large text still fits', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      const _FilterHost(
        locale: Locale('en'),
        themeMode: ThemeMode.dark,
        slug: 'electronics-phones',
      ),
    );
    await tester.tap(find.byKey(const Key('open-filters')));
    await tester.pumpAndSettle();
    expect(find.text('Manufacturer'), findsOneWidget);
    expect(find.text('Mileage'), findsNothing);
    expect(find.text('Condition'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final make = tester.getRect(find.byKey(const Key('filter-manufacturer')));
    expect(make.right, lessThanOrEqualTo(400));
  });

  testWidgets('the apply action stays above the keyboard', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
    });
    await tester.pumpWidget(
      const _FilterHost(locale: Locale('en'), themeMode: ThemeMode.light),
    );
    await tester.tap(find.byKey(const Key('open-filters')));
    await tester.pumpAndSettle();
    final apply = tester.getRect(find.byKey(const Key('apply-filters')));
    expect(apply.bottom, lessThanOrEqualTo(520));
    expect(tester.takeException(), isNull);
  });

  testWidgets('category listing screens do not show the old filter button', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(402, 874),
      initialLocation: AppRoutes.categoryFeed(
        'vehicles',
        subcategory: 'vehicles-classic-cars',
      ),
    );
    expect(find.byKey(const Key('open-filters')), findsNothing);
    expect(find.text('Filter'), findsNothing);
    expect(find.text('تصفية'), findsNothing);
    expect(find.byKey(const Key('category-sort')), findsOneWidget);
    expect(find.byKey(const Key('vehicle-quick-filters')), findsOneWidget);
    expect(find.byType(Drawer), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FilterHost extends StatefulWidget {
  const _FilterHost({
    required this.locale,
    required this.themeMode,
    this.slug = 'vehicles-classic-cars',
    this.initial = BrowseCriteria.empty,
  });

  final Locale locale;
  final ThemeMode themeMode;
  final String slug;
  final BrowseCriteria initial;

  @override
  State<_FilterHost> createState() => _FilterHostState();
}

class _FilterHostState extends State<_FilterHost> {
  final _key = GlobalKey<ScaffoldState>();
  late BrowseCriteria _applied = widget.initial;
  var _loads = 0;

  @override
  Widget build(BuildContext context) {
    final theme = widget.themeMode == ThemeMode.dark
        ? AppTheme.dark(widget.locale)
        : AppTheme.light(widget.locale);
    return MaterialApp(
      locale: widget.locale,
      theme: theme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        key: _key,
        drawer: Drawer(
          width: 352,
          child: ListingFilterDrawer(
            slug: widget.slug,
            browse: _applied,
            job: JobSearchCriteria.empty,
            onApply: (browse, _) {
              setState(() {
                _applied = browse;
                _loads++;
              });
            },
            onReset: () {
              setState(() {
                _applied = BrowseCriteria.empty;
                _loads++;
              });
            },
          ),
        ),
        body: Column(
          children: [
            Text('loads-$_loads'),
            Text(_applied.condition ?? 'none'),
            ListingFilterButton(
              active: _applied.isActive,
              onPressed: () => _key.currentState?.openDrawer(),
            ),
          ],
        ),
      ),
    );
  }
}
