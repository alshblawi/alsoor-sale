import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/profile/presentation/business_glass_button.dart';

void main() {
  for (final dark in [false, true]) {
    for (final arabic in [true, false]) {
      testWidgets(
        'the management label stays centered in ${arabic ? 'Arabic' : 'English'} ${dark ? 'dark' : 'light'} mode',
        (tester) async {
          final label = arabic ? 'إدارة مكتبي' : 'Manage my dealership';
          await tester.binding.setSurfaceSize(const Size(390, 844));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(
            MaterialApp(
              locale: Locale(arabic ? 'ar' : 'en'),
              theme: dark ? AppTheme.dark(Locale(arabic ? 'ar' : 'en')) : AppTheme.light(Locale(arabic ? 'ar' : 'en')),
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    key: const Key('profile-card'),
                    width: 350,
                    child: BusinessGlassButton(
                      key: const Key('profile-business-glass'),
                      label: label,
                      onPressed: () {},
                    ),
                  ),
                ),
              ),
            ),
          );
          final card = tester.getRect(find.byKey(const Key('profile-card')));
          final button = tester.getRect(find.byKey(const Key('profile-business-glass')));
          final text = tester.getRect(find.text(label));
          expect((button.center.dx - card.center.dx).abs(), lessThan(1));
          expect((text.center.dx - button.center.dx).abs(), lessThan(1));
          expect((text.center.dy - button.center.dy).abs(), lessThan(1));
          expect(tester.widget<Text>(find.text(label)).textAlign, TextAlign.center);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
