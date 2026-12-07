import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/theme/app_palette.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/core/theme/app_tokens.dart';
import 'package:foursale_pro/features/ads/presentation/listing_description_card.dart';
import 'package:foursale_pro/shared/widgets/content_text.dart';

void main() {
  Future<void> pumpCard(
    WidgetTester tester, {
    required Widget child,
    ThemeData? theme,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.light(),
        home: Scaffold(body: child),
      ),
    );
  }

  testWidgets('description sits in a rounded themed card', (tester) async {
    await pumpCard(
      tester,
      child: const ListingDescriptionCard(
        text: 'Fresh Camry with service history',
      ),
    );

    final card = tester.widget<DecoratedBox>(
      find.byKey(const Key('listing-description-card')),
    );
    final decoration = card.decoration as BoxDecoration;
    expect(decoration.borderRadius, AppRadii.lgAll);
    expect(decoration.border, isA<Border>());
    expect(decoration.color, AppPalette.light.surface);
    expect(find.byKey(const Key('listing-description')), findsOneWidget);
    expect(find.text('Fresh Camry with service history'), findsOneWidget);
  });

  testWidgets('Arabic description keeps RTL while English stays LTR', (
    tester,
  ) async {
    await pumpCard(
      tester,
      child: const Column(
        children: [
          ListingDescriptionCard(text: 'سيارة بحالة ممتازة'),
          ListingDescriptionCard(text: 'Excellent condition'),
        ],
      ),
    );

    final arabic = tester.widget<ContentText>(
      find.descendant(
        of: find.byWidgetPredicate(
          (widget) =>
              widget is ListingDescriptionCard &&
              widget.text == 'سيارة بحالة ممتازة',
        ),
        matching: find.byType(ContentText),
      ),
    );
    final english = tester.widget<ContentText>(
      find.descendant(
        of: find.byWidgetPredicate(
          (widget) =>
              widget is ListingDescriptionCard &&
              widget.text == 'Excellent condition',
        ),
        matching: find.byType(ContentText),
      ),
    );
    expect(arabic.textDirection, TextDirection.rtl);
    expect(english.textDirection, TextDirection.ltr);
  });

  testWidgets('dark mode uses the dark surface and border tokens', (
    tester,
  ) async {
    await pumpCard(
      tester,
      theme: AppTheme.dark(),
      child: const ListingDescriptionCard(text: 'Night listing notes'),
    );

    final card = tester.widget<DecoratedBox>(
      find.byKey(const Key('listing-description-card')),
    );
    final decoration = card.decoration as BoxDecoration;
    expect(decoration.color, AppPalette.dark.surface);
    final border = decoration.border as Border;
    expect(border.top.color, AppPalette.dark.silver100);
  });
}
