import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/splash/presentation/splash_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    LaunchSequence.splashFinished.value = false;
  });

  testWidgets('the website opens directly without the splash', (tester) async {
    await tester.pumpWidget(
      const AppBoot(
        showSplash: false,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Text('site'),
        ),
      ),
    );

    expect(find.text('site'), findsOneWidget);
    expect(find.byType(SplashView), findsNothing);
    expect(LaunchSequence.splashFinished.value, isTrue);
  });

  testWidgets('phones still cover the app with the splash', (tester) async {
    await tester.pumpWidget(
      const AppBoot(
        showSplash: true,
        hold: true,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Text('app'),
        ),
      ),
    );

    expect(find.byType(SplashView), findsOneWidget);
    expect(LaunchSequence.splashFinished.value, isFalse);
  });
}
