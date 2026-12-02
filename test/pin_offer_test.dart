import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/listings/domain/pin_offer.dart';
import 'package:foursale_pro/features/listings/presentation/pin_offer_screen.dart';

void main() {
  void usePhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(440, 956);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('the pin offer starts with no plan selected', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(_app(const Locale('en'), Brightness.light));
    await tester.pumpAndSettle();

    expect(find.text('Pin your listing'), findsOneWidget);
    expect(find.text('Payment Coming Soon'), findsOneWidget);
    expect(find.text('No, Thanks'), findsOneWidget);
    expect(find.text('KD 3.000'), findsOneWidget);
    expect(find.text('KD 0.500'), findsOneWidget);
    expect(find.text('KD 6.000'), findsOneWidget);
    expect(find.text('KD 1.000'), findsOneWidget);
    expect(find.text('KD 10.000'), findsOneWidget);
    expect(find.text('KD 2.000'), findsOneWidget);
    expect(find.text('83% OFF'), findsNWidgets(2));
    expect(find.text('80% OFF'), findsOneWidget);
    expect(find.text('7 days'), findsOneWidget);
    expect(find.textContaining('٠'), findsNothing);

    final was = tester.widget<Text>(find.byKey(const Key('pin-was-7')));
    final price = tester.widget<Text>(find.byKey(const Key('pin-price-7')));
    expect(was.style?.color, const Color(0xFF8E8E93));
    expect(was.style?.decoration, TextDecoration.none);
    expect(was.style?.fontSize, 13);
    expect(price.style?.color, const Color(0xFF2F80ED));
    expect(price.style?.fontWeight, FontWeight.w800);
    expect(price.style?.fontSize, greaterThan(was.style?.fontSize ?? 0));
    expect(
      tester.getTopLeft(find.byKey(const Key('pin-was-7'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('pin-price-7'))).dy),
    );
    expect(find.byKey(const Key('pin-strike-7')), findsOneWidget);

    final pay = tester.widget<FilledButton>(
      find.byKey(const Key('pin-offer-pay')),
    );
    expect(pay.onPressed, isNull);

    await tester.tap(find.byKey(const Key('pin-plan-14')));
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('pin-offer-pay')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('Arabic keeps Latin prices and both reading directions', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(_app(const Locale('ar'), Brightness.dark));
    await tester.pumpAndSettle();

    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('pin-offer-title'))),
      ),
      TextDirection.rtl,
    );
    expect(find.text('ثبّت إعلانك'), findsOneWidget);
    expect(find.text('الدفع قريباً'), findsOneWidget);
    expect(find.text('لا شكراً'), findsOneWidget);
    expect(find.text('KD 0.500'), findsOneWidget);
    expect(find.text('خصم 83%'), findsNWidgets(2));
    expect(find.text('خصم 80%'), findsOneWidget);
    expect(find.text('7 أيام'), findsOneWidget);
    expect(find.text('30 أيام'), findsOneWidget);
    expect(find.textContaining('٠'), findsNothing);
    expect(find.textContaining('٣'), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(const Key('pin-was-7'))).style?.color,
      const Color(0xFF8E8E93),
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('pin-price-7'))).style?.color,
      const Color(0xFF2F80ED),
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('pin-was-7'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('pin-price-7'))).dy),
    );
  });

  testWidgets('No Thanks declines and payment waits for a plan', (
    tester,
  ) async {
    final result = await _open(tester);
    usePhone(tester);
    await tester.pump();
    await tester.tap(find.byKey(const Key('pin-offer-pay')));
    await tester.pump();
    expect(find.byKey(const Key('pin-offer-title')), findsOneWidget);

    await tester.tap(find.byKey(const Key('pin-offer-skip')));
    await tester.pumpAndSettle();
    expect(result.value, isA<ListingPinDeclined>());
  });

  testWidgets('a chosen plan does not start payment', (tester) async {
    final result = await _open(tester);
    usePhone(tester);
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('pin-plan-30')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pin-plan-30')));
    await tester.pump();
    expect(find.text('KD 2.000'), findsOneWidget);
    await tester.tap(find.byKey(const Key('pin-offer-pay')));
    await tester.pumpAndSettle();
    expect(result.value, isA<Object>());
    expect(result.value, isNot(isA<ListingPinSelected>()));
    expect(find.byKey(const Key('pin-offer-title')), findsOneWidget);
  });
}

Future<ValueNotifier<Object?>> _open(WidgetTester tester) async {
  final result = ValueNotifier<Object?>(const Object());
  await tester.pumpWidget(
    _app(
      const Locale('en'),
      Brightness.light,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              result.value = await showListingPinOffer(context);
            },
            child: const Text('open-offer'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open-offer'));
  await tester.pumpAndSettle();
  return result;
}

Widget _app(Locale locale, Brightness brightness, {Widget? home}) {
  return MaterialApp(
    locale: locale,
    theme: brightness == Brightness.dark
        ? AppTheme.dark(locale)
        : AppTheme.light(locale),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home ?? const ListingPinOfferScreen(),
  );
}
