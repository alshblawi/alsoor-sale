import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/categories/presentation/category_hub_screen.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_listings_repository.dart';

void main() {
  testWidgets('the add tab opens the two-step vehicle form', (tester) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada Lovelace',
        username: 'ada',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      listingsRepository: ScriptedListingsRepository(),
      initialLocation: AppRoutes.addAd,
    );

    expect(find.text('Choose a category'), findsNothing);
    expect(find.text('Add photos, price and details'), findsNothing);
    expect(find.text('Publish and chat with buyers'), findsNothing);
    expect(find.byKey(const Key('category-field')), findsOneWidget);
    expect(find.text('Required'), findsNothing);
    final optional = tester.widget<Text>(find.text('Optional').first);
    expect(optional.style?.color, isNot(const Color(0xFFEF4444)));
    expect(find.text('Step 1 of 2'), findsNothing);

    await tester.tap(find.byKey(const Key('category-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-vehicles')));
    await tester.pumpAndSettle();

    expect(find.byType(CategoryHubScreen), findsOneWidget);
    expect(find.text('New Cars'), findsOneWidget);
    expect(find.text('Used Cars'), findsOneWidget);
    await tester.tap(find.byKey(const Key('category-hub-vehicles-new-cars')));
    await tester.pumpAndSettle();

    expect(find.text('Step 1 of 2'), findsOneWidget);
    expect(find.text('Step 2 of 2'), findsNothing);
    expect(find.byKey(const Key('vehicle-step-circle-1')), findsOneWidget);
    expect(find.byKey(const Key('vehicle-step-circle-2')), findsOneWidget);
    expect(find.text('Choose a category'), findsNothing);
    expect(find.text('Manufacturer'), findsOneWidget);
    expect(find.text('Brand Country of Origin'), findsNothing);
    expect(find.text('Car model'), findsOneWidget);
    expect(find.text('Year'), findsOneWidget);
    expect(find.byKey(const Key('vehicle-condition')), findsOneWidget);
    expect(find.byKey(const Key('vehicle-continue')), findsOneWidget);
    expect(find.text('Appearance'), findsNothing);
    expect(find.text('New Cars'), findsWidgets);

    await tester.tap(
      find.byWidgetPredicate((widget) {
        final key = widget.key;
        return key is ValueKey<String> && key.value.startsWith('choice-make-');
      }),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('filter-option-search')), 'Toyota');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-option-toyota')));
    await tester.pumpAndSettle();
    expect(find.text('Brand Country of Origin'), findsNothing);

    await tester.tap(find.byKey(const Key('vehicle-subcategory-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-hub-vehicles-parts')));
    await tester.pumpAndSettle();

    expect(find.text('Step 1 of 2'), findsNothing);
    expect(find.text('Spare Parts'), findsWidgets);
    expect(find.text('Brand Country of Origin'), findsNothing);
    expect(find.text('Choose a category'), findsNothing);
    expect(find.byKey(const Key('category-field')), findsOneWidget);
  });

  testWidgets('Arabic vehicle listing uses the same two steps', (tester) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada Lovelace',
        username: 'ada',
        preferredLanguage: 'ar',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar'},
      authRepository: auth,
      listingsRepository: ScriptedListingsRepository(),
      initialLocation: AppRoutes.addAd,
    );

    await tester.tap(find.byKey(const Key('category-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-vehicles')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-hub-vehicles-new-cars')));
    await tester.pumpAndSettle();

    expect(find.text('الخطوة 1 من 2'), findsOneWidget);
    expect(find.text('الخطوة 2 من 2'), findsNothing);
    expect(find.byKey(const Key('vehicle-step-circle-1')), findsOneWidget);
    expect(find.byKey(const Key('vehicle-step-circle-2')), findsOneWidget);
    expect(find.text('الشركة المصنعة'), findsOneWidget);
    expect(find.text('بلد منشأ الماركة'), findsNothing);
    expect(find.text('نوع السيارة'), findsOneWidget);
    expect(find.text('المظهر'), findsNothing);
  });
}
