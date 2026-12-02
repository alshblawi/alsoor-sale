import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/categories/presentation/category_hub_screen.dart';
import 'package:foursale_pro/features/add_ad/presentation/create_ad_form.dart';
import 'package:foursale_pro/features/add_ad/presentation/required_fields.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/features/listings/presentation/plate_privacy_sheet.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:go_router/go_router.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_listings_repository.dart';

const _owner = UserProfile(
  id: 'user-1',
  displayName: 'Ada Lovelace',
  username: 'ada',
  preferredLanguage: 'en',
  status: 'active',
  suspendedUntil: null,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a selected car model continues to the second step', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(profile: _owner);
    addTearDown(auth.dispose);
    final listings = _RecordingListings();
    final photo = ListingImage(
      bytes: Uint8List.fromList(const [1, 2, 3, 4]),
      mimeType: 'image/png',
    );
    await pumpApp(
      tester,
      size: const Size(900, 5000),
      authRepository: auth,
      listingsRepository: listings,
      router: GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => CreateAdForm(initialPhotos: [photo]),
          ),
          GoRoute(
            path: AppRoutes.myAds,
            builder: (_, _) => const Scaffold(body: Text('My ads')),
          ),
        ],
      ),
    );

    await _openNewCars(tester);
    await _selectMake(tester, 'Toyota', 'toyota');
    await _openChoice(tester, 'choice-model-');
    await tester.tap(find.text('Camry').last);
    await tester.pumpAndSettle();
    await _openDropdown(tester, const ValueKey<String>('year-null'));
    await tester.tap(find.text('2020').last);
    await tester.pumpAndSettle();
    await _reveal(tester, find.byKey(const Key('title-field')));
    await tester.enterText(
      find.byKey(const Key('title-field')),
      'Toyota Camry',
    );
    await _reveal(tester, find.byKey(const Key('description-field')));
    await tester.enterText(
      find.byKey(const Key('description-field')),
      'Clean car',
    );
    await _reveal(tester, find.byKey(const Key('price-field')));
    await tester.enterText(find.byKey(const Key('price-field')), '2500');
    await _openDropdown(tester, const ValueKey<String>('location-1'));
    await tester.tap(find.text('Capital').last);
    await tester.pumpAndSettle();
    await _reveal(tester, find.byKey(const Key('phone-field')));
    await tester.enterText(find.byKey(const Key('phone-field')), '50000000');
    await _reveal(tester, find.byKey(const Key('phone-consent')));
    await tester.tap(find.byKey(const Key('phone-consent')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('vehicle-continue')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('vehicle-continue')), findsNothing);
    expect(find.text('Appearance'), findsWidgets);
    expect(find.byKey(const Key('publish-ad-button')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('publish-ad-button')));
    await tester.tap(find.byKey(const Key('publish-ad-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pin-offer-skip')));
    await tester.pumpAndSettle();

    expect(listings.calls, 1);
    expect(listings.draft?.categorySlug, 'vehicles-new-cars');
    expect(listings.draft?.attributes['make'], 'toyota');
    expect(listings.draft?.attributes['model'], 'camry');
    expect(listings.draft?.images, [photo]);
    expect(find.text('Your ad is published.'), findsOneWidget);
    expect(find.text('My ads'), findsOneWidget);
  });

  testWidgets('car step 2 back returns to step 1 with the same details', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(profile: _owner);
    addTearDown(auth.dispose);
    final photo = ListingImage(
      bytes: Uint8List.fromList(const [1, 2, 3, 4]),
      mimeType: 'image/png',
    );
    await pumpApp(
      tester,
      size: const Size(900, 5000),
      authRepository: auth,
      listingsRepository: ScriptedListingsRepository(),
      router: GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => CreateAdForm(initialPhotos: [photo]),
          ),
        ],
      ),
    );

    await _openNewCars(tester);
    await _selectMake(tester, 'Toyota', 'toyota');
    await _openChoice(tester, 'choice-model-');
    await tester.tap(find.text('Camry').last);
    await tester.pumpAndSettle();
    await _openDropdown(tester, const ValueKey<String>('year-null'));
    await tester.tap(find.text('2020').last);
    await tester.pumpAndSettle();
    await _reveal(tester, find.byKey(const Key('title-field')));
    await tester.enterText(
      find.byKey(const Key('title-field')),
      'Toyota Camry',
    );
    await _reveal(tester, find.byKey(const Key('description-field')));
    await tester.enterText(
      find.byKey(const Key('description-field')),
      'Clean car',
    );
    await _reveal(tester, find.byKey(const Key('price-field')));
    await tester.enterText(find.byKey(const Key('price-field')), '2500');
    await _openDropdown(tester, const ValueKey<String>('location-1'));
    await tester.tap(find.text('Capital').last);
    await tester.pumpAndSettle();
    await _reveal(tester, find.byKey(const Key('phone-field')));
    await tester.enterText(find.byKey(const Key('phone-field')), '50000000');
    await _reveal(tester, find.byKey(const Key('phone-consent')));
    await tester.tap(find.byKey(const Key('phone-consent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('vehicle-continue')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('publish-ad-button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('app-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vehicle-continue')), findsOneWidget);
    expect(find.byKey(const Key('publish-ad-button')), findsOneWidget);
    expect(find.text('Toyota Camry'), findsWidgets);
    expect(find.text('Camry'), findsWidgets);

    await tester.tap(find.byKey(const Key('vehicle-continue')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('publish-ad-button')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vehicle-continue')), findsOneWidget);
    expect(find.byKey(const Key('publish-ad-button')), findsOneWidget);
    expect(find.text('Toyota Camry'), findsWidgets);
  });

  testWidgets('a failed publish stays on the form and can be tried again', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(profile: _owner);
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      size: const Size(900, 5000),
      authRepository: auth,
      listingsRepository: ScriptedListingsRepository(),
      router: GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => CreateAdForm(
              initialPhotos: [
                ListingImage(
                  bytes: Uint8List.fromList(const [9, 8, 7]),
                  mimeType: 'image/png',
                ),
              ],
            ),
          ),
        ],
      ),
    );

    await _openNewCars(tester);
    await _selectMake(tester, 'Toyota', 'toyota');
    await _openChoice(tester, 'choice-model-');
    await tester.tap(find.text('Camry').last);
    await tester.pumpAndSettle();
    await _openDropdown(tester, const ValueKey<String>('year-null'));
    await tester.tap(find.text('2020').last);
    await tester.pumpAndSettle();
    await _reveal(tester, find.byKey(const Key('title-field')));
    await tester.enterText(
      find.byKey(const Key('title-field')),
      'Toyota Camry',
    );
    await _reveal(tester, find.byKey(const Key('description-field')));
    await tester.enterText(
      find.byKey(const Key('description-field')),
      'Clean car',
    );
    await _reveal(tester, find.byKey(const Key('price-field')));
    await tester.enterText(find.byKey(const Key('price-field')), '2500');
    await _openDropdown(tester, const ValueKey<String>('location-1'));
    await tester.tap(find.text('Capital').last);
    await tester.pumpAndSettle();
    await _reveal(tester, find.byKey(const Key('phone-field')));
    await tester.enterText(find.byKey(const Key('phone-field')), '50000000');
    await _reveal(tester, find.byKey(const Key('phone-consent')));
    await tester.tap(find.byKey(const Key('phone-consent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('vehicle-continue')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('publish-ad-button')));
    await tester.tap(find.byKey(const Key('publish-ad-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pin-offer-skip')));
    await tester.pumpAndSettle();

    expect(
      find.text('The ad could not be published. Try again.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('publish-ad-button')), findsOneWidget);
    expect(find.text('My ads'), findsNothing);
  });

  testWidgets('used classic and scrap cars use the same Continue step', (
    tester,
  ) async {
    for (final slug in const [
      'vehicles-used-cars',
      'vehicles-classic-cars',
      'vehicles-scrap-cars',
    ]) {
      final auth = RestoredSessionRepository(profile: _owner);
      addTearDown(auth.dispose);
      await pumpApp(
        tester,
        size: const Size(900, 5000),
        authRepository: auth,
        listingsRepository: ScriptedListingsRepository(),
        router: GoRouter(
          initialLocation: '/',
          routes: [GoRoute(path: '/', builder: (_, _) => const CreateAdForm())],
        ),
      );
      await tester.tap(find.byKey(const Key('category-field')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('category-vehicles')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('category-hub-$slug')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('vehicle-continue')), findsOneWidget);
      expect(find.byKey(const Key('publish-ad-button')), findsOneWidget);
    }
  });

  testWidgets('motorcycles and furniture publish from one page', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(profile: _owner);
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      listingsRepository: ScriptedListingsRepository(),
      initialLocation: AppRoutes.addAd,
    );

    await tester.tap(find.byKey(const Key('category-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-vehicles')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('category-hub-vehicles-motorcycles')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('vehicle-continue')), findsNothing);
    expect(find.byKey(const Key('publish-ad-button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('category-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-furniture')));
    await tester.pumpAndSettle();
    expect(find.byType(CategoryHubScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('category-hub-furniture-living')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('vehicle-continue')), findsNothing);
    final publish = find.byKey(const Key('publish-ad-button'));
    expect(publish, findsOneWidget);
    await tester.ensureVisible(publish);
    await tester.tap(publish);
    await tester.pumpAndSettle();
    expect(publish, findsOneWidget);
    expect(find.byType(MissingFieldsNotice), findsOneWidget);
  });

  testWidgets('showing the plate keeps the original image', (tester) async {
    PlatePrivacyChoice? choice;
    Uint8List? source;
    final auth = RestoredSessionRepository(profile: _owner);
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      router: GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  choice = await showPlatePrivacySheet(
                    context,
                    image: ListingImage(bytes: source!, mimeType: 'image/png'),
                  );
                },
                child: const Text('Open plate'),
              ),
            ),
          ),
        ],
      ),
    );

    source = await tester.runAsync(_redPng);
    await tester.tap(find.text('Open plate'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('plate-privacy-show')), findsOneWidget);
    expect(find.byKey(const Key('plate-privacy-hide')), findsOneWidget);
    await tester.tap(find.byKey(const Key('plate-privacy-show')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plate-privacy-use')));
    await tester.pumpAndSettle();

    expect(choice?.hidden, isFalse);
    expect(choice?.image.bytes, source);
  });

  testWidgets('hiding a plate through the dialog returns covered bytes', (
    tester,
  ) async {
    PlatePrivacyChoice? choice;
    Uint8List? source;
    final auth = RestoredSessionRepository(profile: _owner);
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      router: GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  choice = await showPlatePrivacySheet(
                    context,
                    image: ListingImage(bytes: source!, mimeType: 'image/png'),
                  );
                },
                child: const Text('Open plate'),
              ),
            ),
          ),
        ],
      ),
    );

    source = await tester.runAsync(_redPng);
    await tester.tap(find.text('Open plate'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plate-privacy-hide')));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    await tester.pump();
    expect(find.byKey(const Key('plate-privacy-review')), findsOneWidget);
    await tester.tap(find.byKey(const Key('plate-privacy-use')));
    await tester.pumpAndSettle();

    expect(choice?.hidden, isTrue);
    expect(choice?.image.bytes, isNot(equals(source)));
    expect(choice?.image.mimeType, 'image/png');
  });
}

Future<void> _openNewCars(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('category-field')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('category-vehicles')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('category-hub-vehicles-new-cars')));
  await tester.pumpAndSettle();
}

Future<void> _selectMake(
  WidgetTester tester,
  String query,
  String value,
) async {
  await tester.tap(
    find.byWidgetPredicate((widget) {
      final key = widget.key;
      return key is ValueKey<String> && key.value.startsWith('choice-make-');
    }),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('filter-option-search')), query);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('filter-option-$value')));
  await tester.pumpAndSettle();
}

Future<void> _openChoice(WidgetTester tester, String prefix) async {
  final field = find.byWidgetPredicate((widget) {
    final key = widget.key;
    return key is ValueKey<String> && key.value.startsWith(prefix);
  });
  await _reveal(tester, field);
  await tester.tap(field);
  await tester.pumpAndSettle();
}

Future<void> _openDropdown(WidgetTester tester, ValueKey<String> key) async {
  final field = find.byKey(key);
  await _reveal(tester, field);
  await tester.tap(field);
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester, Finder field) async {
  final scrollable = find.byWidgetPredicate(
    (widget) =>
        widget is Scrollable && widget.axisDirection == AxisDirection.down,
  );
  await tester.scrollUntilVisible(field, 400, scrollable: scrollable.first);
  await tester.pumpAndSettle();
}

Future<Uint8List> _redPng() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 40, 20),
    ui.Paint()..color = const ui.Color(0xFFFF0000),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(40, 20);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

class _RecordingListings extends ScriptedListingsRepository {
  ListingDraft? draft;
  var calls = 0;

  @override
  Future<void> publish(
    ListingDraft draft, {
    void Function(int completed, int total)? onProgress,
  }) async {
    calls += 1;
    this.draft = draft;
    final total = draft.images.length;
    onProgress?.call(total, total);
  }
}
