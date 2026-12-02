import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/shared/layout/keyboard_dismiss.dart';

void main() {
  testWidgets('dismissing focus closes the numeric keyboard and keeps the value', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '42');
    await tester.showKeyboard(find.byType(TextField));
    expect(tester.testTextInput.isVisible, isTrue);

    dismissKeyboard();
    await tester.pump();

    expect(tester.testTextInput.isVisible, isFalse);
    expect(controller.text, '42');
    expect(tester.widget<TextField>(find.byType(TextField)).keyboardType, TextInputType.number);
  });

  testWidgets('a route change closes the keyboard and a new field can still open it', (
    tester,
  ) async {
    final observer = KeyboardDismissObserver();
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [observer],
        home: const _NumberScreen(),
      ),
    );

    await tester.showKeyboard(find.byType(TextField));
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tap(find.byKey(const Key('open-next')));
    await tester.pumpAndSettle();

    expect(find.text('Next'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.showKeyboard(find.byType(TextField));
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('autofocus still opens the keyboard after the route dismisses the previous one', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [KeyboardDismissObserver()],
        home: Builder(
          builder: (context) => Scaffold(
            body: TextField(keyboardType: TextInputType.number),
            floatingActionButton: FloatingActionButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => const Scaffold(
                      body: TextField(autofocus: true),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.showKeyboard(find.byType(TextField));
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(tester.testTextInput.isVisible, isTrue);
  });
}

class _NumberScreen extends StatelessWidget {
  const _NumberScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: TextField(keyboardType: TextInputType.number),
      floatingActionButton: FloatingActionButton(
        key: const Key('open-next'),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => const Scaffold(
                body: Column(
                  children: [
                    Text('Next'),
                    TextField(keyboardType: TextInputType.number),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
