import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/theme/app_palette.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/account/presentation/menu_page.dart';

void main() {
  testWidgets('a pushed menu page covers the screen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const MenuPage(title: 'Settings', body: Text('Body')),
      ),
    );

    final context = tester.element(find.text('Body'));
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, context.palette.background);
    expect(scaffold.backgroundColor, isNot(Colors.transparent));
  });
}
