import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_palette.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/core/theme/app_tokens.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/presentation/category_colors.dart';
import 'package:foursale_pro/features/categories/presentation/widgets/category_glyph.dart';
import 'package:foursale_pro/features/categories/presentation/widgets/category_tile.dart';

const _expectedEmoji = {
  AdCategory.vehicles: '🚗',
  AdCategory.realEstate: '🏠',
  AdCategory.electronics: '💻',
  AdCategory.contracting: '👷🏻‍♂️',
  AdCategory.services: '🛎️',
  AdCategory.camping: '🏕️',
  AdCategory.sports: '🏀',
  AdCategory.animals: '🐾',
  AdCategory.fashionFamily: '👕',
  AdCategory.childrensToys: '🧸',
  AdCategory.agriculture: '🌿',
  AdCategory.gifts: '🎁',
  AdCategory.furniture: '🛋️',
  AdCategory.jobs: '💼',
  AdCategory.education: '📚',
  AdCategory.digitalStores: '🛍️',
  AdCategory.miscellaneous: '🏷️',
};

void main() {
  test('every category fill is unique and readable on its card', () {
    for (final brightness in Brightness.values) {
      final fills = <int>{};
      final card = brightness == Brightness.dark
          ? AppPalette.dark.surface
          : AppPalette.light.surface;
      for (final category in AdCategory.values) {
        final fill = categoryFill(category, brightness);
        expect(fills.add(fill.toARGB32()), isTrue, reason: category.name);
        expect(
          _contrast(fill, card),
          greaterThanOrEqualTo(3),
          reason: '${category.name} $brightness',
        );
      }
      expect(fills, hasLength(AdCategory.values.length));
    }
  });

  test('every category uses its specified emoji', () {
    expect(_expectedEmoji.keys, AdCategory.values.toSet());
    for (final category in AdCategory.values) {
      expect(category.emoji, _expectedEmoji[category], reason: category.name);
    }
  });

  testWidgets('light category cards use a square photograph', (tester) async {
    await _pumpTile(tester, Brightness.light);
    _expectVehicleTile(tester, Brightness.light);
  });

  testWidgets('dark category cards use a square photograph', (tester) async {
    await _pumpTile(tester, Brightness.dark);
    _expectVehicleTile(tester, Brightness.dark);
  });

  testWidgets('a phone grid shows three square cards per row', (tester) async {
    await _pumpGrid(tester, const Locale('en'), const Size(390, 844));
    expect(find.byType(CategoryTile), findsNWidgets(AdCategory.values.length));
    final vehicles = tester.getTopLeft(
      find.byKey(const Key('category-vehicles')),
    );
    final estate = tester.getTopLeft(
      find.byKey(const Key('category-real-estate')),
    );
    expect(estate.dx, greaterThan(vehicles.dx));
    _expectThreeColumns(tester);
    expect(
      tester.widget<Text>(find.text('Vehicles')).textAlign,
      TextAlign.center,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a small iPhone keeps three square cards without overflow', (
    tester,
  ) async {
    await _pumpGrid(tester, const Locale('en'), const Size(320, 700));
    _expectThreeColumns(tester);
    final image = _imageSize(tester, 'category-vehicles');
    expect(image.width, lessThan(120));
    expect(tester.takeException(), isNull);
  });

  testWidgets('an iPad grid stays at four cards inside the shared width', (
    tester,
  ) async {
    await _pumpGrid(tester, const Locale('en'), const Size(1024, 1366));
    _expectFourColumns(tester);
    expect(tester.getSize(find.byType(Wrap)).width, closeTo(720, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('an Arabic category grid starts on the right', (tester) async {
    await _pumpGrid(tester, const Locale('ar'), const Size(390, 844));
    final vehicles = tester.getTopLeft(
      find.byKey(const Key('category-vehicles')),
    );
    final estate = tester.getTopLeft(
      find.byKey(const Key('category-real-estate')),
    );
    expect(vehicles.dx, greaterThan(estate.dx));
    _expectThreeColumns(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an Arabic dark grid does not overflow on a small iPhone', (
    tester,
  ) async {
    await _pumpGrid(
      tester,
      const Locale('ar'),
      const Size(320, 700),
      brightness: Brightness.dark,
    );
    _expectThreeColumns(tester);
    expect(find.text('المركبات'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('every category mark is a shared photograph', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Wrap(
            children: [
              for (final category in AdCategory.values)
                CategoryGlyph(category: category),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CategoryGlyph), findsNWidgets(AdCategory.values.length));
    expect(find.byType(CategoryPhoto), findsNWidgets(AdCategory.values.length));
    expect(
      find.descendant(
        of: find.byType(CategoryGlyph),
        matching: find.byType(Text),
      ),
      findsNothing,
    );
    for (final category in AdCategory.values) {
      final glyph = find.byWidgetPredicate(
        (widget) => widget is CategoryGlyph && widget.category == category,
      );
      final box = tester.renderObject<RenderBox>(glyph);
      expect(box.size, const Size.square(48));
    }
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpTile(WidgetTester tester, Brightness brightness) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: brightness == Brightness.dark
          ? ThemeMode.dark
          : ThemeMode.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 160,
            child: CategoryTile(category: AdCategory.vehicles, onTap: () {}),
          ),
        ),
      ),
    ),
  );
}

void _expectVehicleTile(WidgetTester tester, Brightness brightness) {
  final aspect = tester.widget<AspectRatio>(find.byType(AspectRatio));
  expect(aspect.aspectRatio, 1);
  final box = tester.renderObject<RenderBox>(find.byType(AspectRatio));
  expect(box.size.width, box.size.height);
  expect(box.size.width, greaterThan(64));
  expect(find.text('Vehicles'), findsOneWidget);
  expect(
    find.descendant(
      of: find.byType(CategoryTile),
      matching: find.byType(CategoryGlyph),
    ),
    findsNothing,
  );
  final decoration =
      tester.widget<DecoratedBox>(find.byType(DecoratedBox).first).decoration
          as BoxDecoration;
  expect(decoration.borderRadius, AppRadii.lgAll);
  final border = decoration.border! as Border;
  final palette = brightness == Brightness.dark
      ? AppPalette.dark
      : AppPalette.light;
  expect(
    border.top.color,
    brightness == Brightness.dark
        ? palette.silver200
        : const Color(0xFFE6E6E6),
  );
}

Future<void> _pumpGrid(
  WidgetTester tester,
  Locale locale,
  Size size, {
  Brightness brightness = Brightness.light,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  return tester.pumpWidget(
    MaterialApp(
      locale: locale,
      theme: AppTheme.light(locale),
      darkTheme: AppTheme.dark(locale),
      themeMode: brightness == Brightness.dark
          ? ThemeMode.dark
          : ThemeMode.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: CustomScrollView(
          slivers: [SliverCategoryGrid(onSelected: (_) {}, animate: false)],
        ),
      ),
    ),
  );
}

void _expectThreeColumns(WidgetTester tester) {
  final vehicles = tester.getTopLeft(
    find.byKey(const Key('category-vehicles')),
  );
  final electronics = tester.getTopLeft(
    find.byKey(const Key('category-electronics')),
  );
  final contracting = tester.getTopLeft(
    find.byKey(const Key('category-contracting')),
  );
  final education = tester.getTopLeft(
    find.byKey(const Key('category-education')),
  );
  final miscellaneous = tester.getTopLeft(
    find.byKey(const Key('category-miscellaneous')),
  );
  expect(electronics.dy, closeTo(vehicles.dy, 1));
  expect(contracting.dy, greaterThan(vehicles.dy + 20));
  expect(miscellaneous.dy, greaterThan(education.dy));
  final vehiclesImage = _imageSize(tester, 'category-vehicles');
  final fashionImage = _imageSize(tester, 'category-fashion-family');
  expect(fashionImage, vehiclesImage);
  expect(vehiclesImage.width, closeTo(vehiclesImage.height, 0.5));
}

void _expectFourColumns(WidgetTester tester) {
  final vehicles = tester.getTopLeft(
    find.byKey(const Key('category-vehicles')),
  );
  final contracting = tester.getTopLeft(
    find.byKey(const Key('category-contracting')),
  );
  final services = tester.getTopLeft(
    find.byKey(const Key('category-services')),
  );
  final education = tester.getTopLeft(
    find.byKey(const Key('category-education')),
  );
  final miscellaneous = tester.getTopLeft(
    find.byKey(const Key('category-miscellaneous')),
  );
  expect(contracting.dy, closeTo(vehicles.dy, 1));
  expect(services.dy, greaterThan(vehicles.dy + 20));
  expect(miscellaneous.dy, greaterThan(education.dy));
  expect(miscellaneous.dx, closeTo(vehicles.dx, 2));
  final vehiclesImage = _imageSize(tester, 'category-vehicles');
  final fashionImage = _imageSize(tester, 'category-fashion-family');
  expect(fashionImage, vehiclesImage);
  expect(vehiclesImage.width, closeTo(vehiclesImage.height, 0.5));
}

Size _imageSize(WidgetTester tester, String key) {
  return tester.getSize(
    find.descendant(
      of: find.byKey(Key(key)),
      matching: find.byType(AspectRatio),
    ),
  );
}

double _contrast(Color foreground, Color background) {
  final lighter = math.max(_luminance(foreground), _luminance(background));
  final darker = math.min(_luminance(foreground), _luminance(background));
  return (lighter + 0.05) / (darker + 0.05);
}

double _luminance(Color color) {
  double channel(double value) {
    return value <= 0.04045
        ? value / 12.92
        : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
}
