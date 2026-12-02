import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/di/app_scope.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/localization/locale_controller.dart';
import 'package:foursale_pro/core/theme/theme_controller.dart';
import 'package:foursale_pro/features/account/data/account_repository.dart';
import 'package:foursale_pro/features/ads/application/listings_refresh.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/auth/application/auth_controller.dart';
import 'package:foursale_pro/features/auth/data/auth_repository.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/chats/data/chat_repository.dart';
import 'package:foursale_pro/features/listings/data/listings_repository.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/features/location/application/browse_country.dart';
import 'package:foursale_pro/features/location/application/country_detection.dart';
import 'package:foursale_pro/features/location/presentation/browse_country_dialog.dart';
import 'package:foursale_pro/features/location/presentation/startup_permissions.dart';
import 'package:foursale_pro/features/splash/presentation/splash_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/scripted_auth_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    LaunchSequence.splashFinished.value = true;
  });

  tearDown(() {
    LaunchSequence.splashFinished.value = false;
  });

  test('location copy is When In Use on iOS and foreground on Android', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    final english = File(
      'ios/Runner/en.lproj/InfoPlist.strings',
    ).readAsStringSync();
    final arabic = File(
      'ios/Runner/ar.lproj/InfoPlist.strings',
    ).readAsStringSync();
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final source = File(
      'lib/features/location/data/device_country_source.dart',
    ).readAsStringSync();
    final podfile = File('ios/Podfile').readAsStringSync();

    expect(plist, contains('NSLocationWhenInUseUsageDescription'));
    expect(plist.contains('NSLocationAlwaysUsageDescription'), isFalse);
    expect(
      plist.contains('NSLocationAlwaysAndWhenInUseUsageDescription'),
      isFalse,
    );
    expect(podfile, contains("target.name == 'geolocator_apple'"));
    expect(podfile, contains('BYPASS_PERMISSION_LOCATION_ALWAYS=1'));
    expect(english, contains('NSLocationWhenInUseUsageDescription'));
    expect(arabic, contains('NSLocationWhenInUseUsageDescription'));
    expect(arabic, contains('دول الخليج'));
    expect(manifest, contains('ACCESS_COARSE_LOCATION'));
    expect(manifest, contains('ACCESS_FINE_LOCATION'));
    expect(manifest.contains('ACCESS_BACKGROUND_LOCATION'), isFalse);
    expect(source.contains('getPositionStream'), isFalse);
    expect(source, contains('requestPermission'));
  });

  for (final platform in ['iOS', 'Android']) {
    test('$platform grants When In Use once and loads that country', () async {
      final browse = BrowseCountryController(preferences);
      final refresh = ListingsRefresh();
      String? loaded;
      browse.addListener(() {
        loaded = browse.countryId;
        refresh.changed();
      });
      final source = _FakeCountrySource()
        ..access = DeviceLocationAccess.notDetermined
        ..afterRequest = DeviceLocationAccess.whenInUse
        ..point = (latitude: 29.37, longitude: 47.98)
        ..code = 'KW';

      final resolution = await resolveBrowseCountry(
        web: false,
        hasSavedCountry: false,
        alreadyAsked: false,
        source: source,
      );
      final prompt = await applyBrowseCountryResolution(
        resolution: resolution,
        browse: browse,
        preferences: preferences,
        countries: _countries,
      );

      expect(prompt, isNull);
      expect(source.requests, 1);
      expect(source.points, 1);
      expect(browse.countryCode, 'KW');
      expect(loaded, 'kw');
      expect(refresh.generation, 1);
      expect(preferences.getString('browse.latitude'), isNull);
      expect(preferences.getString('browse.longitude'), isNull);
      expect(preferences.getBool(BrowseCountryController.askedKey), isTrue);

      final again = await resolveBrowseCountry(
        web: false,
        hasSavedCountry: browse.countryId != null,
        alreadyAsked:
            preferences.getBool(BrowseCountryController.askedKey) == true,
        source: source..code = 'SA',
      );
      expect(again.outcome, BrowseCountryOutcome.skip);
      expect(source.requests, 1);
      expect(browse.countryCode, 'KW');
    });
  }

  test(
    'a denied permission opens manual choice and is not asked again',
    () async {
      final source = _FakeCountrySource()
        ..access = DeviceLocationAccess.notDetermined
        ..afterRequest = DeviceLocationAccess.denied;
      final first = await resolveBrowseCountry(
        web: false,
        hasSavedCountry: false,
        alreadyAsked: false,
        source: source,
      );
      expect(first.outcome, BrowseCountryOutcome.chooseManually);
      expect(first.prompt, BrowseCountryPrompt.permissionOff);
      expect(first.settings, DeviceSettingsTarget.application);
      expect(source.requests, 1);

      final browse = BrowseCountryController(preferences);
      final prompt = await applyBrowseCountryResolution(
        resolution: first,
        browse: browse,
        preferences: preferences,
        countries: _countries,
      );
      expect(prompt?.offerSettings, isTrue);
      expect(browse.countryId, isNull);

      final second = await resolveBrowseCountry(
        web: false,
        hasSavedCountry: false,
        alreadyAsked:
            preferences.getBool(BrowseCountryController.askedKey) == true,
        source: source,
      );
      expect(second.outcome, BrowseCountryOutcome.skip);
      expect(source.requests, 1);
    },
  );

  test('disabled location services skip the permission dialog', () async {
    final source = _FakeCountrySource()
      ..access = DeviceLocationAccess.servicesDisabled;
    final resolution = await resolveBrowseCountry(
      web: false,
      hasSavedCountry: false,
      alreadyAsked: false,
      source: source,
    );

    expect(source.requests, 0);
    expect(resolution.prompt, BrowseCountryPrompt.permissionOff);
    expect(resolution.settings, DeviceSettingsTarget.locationServices);
  });

  test('a restricted permission is not requested again', () async {
    final source = _FakeCountrySource()
      ..access = DeviceLocationAccess.restricted;
    final resolution = await resolveBrowseCountry(
      web: false,
      hasSavedCountry: false,
      alreadyAsked: false,
      source: source,
    );

    expect(source.requests, 0);
    expect(resolution.offerSettings, isTrue);
    expect(resolution.settings, DeviceSettingsTarget.application);
  });

  test('a country outside the GCC stays unselected', () async {
    final source = _FakeCountrySource()
      ..access = DeviceLocationAccess.whenInUse
      ..point = (latitude: 30.04, longitude: 31.24)
      ..code = 'EG';
    final resolution = await resolveBrowseCountry(
      web: false,
      hasSavedCountry: false,
      alreadyAsked: false,
      source: source,
    );
    final browse = BrowseCountryController(preferences);
    final prompt = await applyBrowseCountryResolution(
      resolution: resolution,
      browse: browse,
      preferences: preferences,
      countries: _countries,
    );

    expect(source.requests, 0);
    expect(resolution.prompt, BrowseCountryPrompt.outsideGcc);
    expect(resolution.offerSettings, isFalse);
    expect(prompt?.countries, hasLength(6));
    expect(browse.countryId, isNull);
  });

  test('a manual country survives the next detection and a restart', () async {
    final browse = BrowseCountryController(preferences);
    await browse.select(
      _countries.firstWhere((country) => country.code == 'OM'),
    );
    final source = _FakeCountrySource()
      ..access = DeviceLocationAccess.whenInUse
      ..point = (latitude: 24.71, longitude: 46.67)
      ..code = 'SA';

    final resolution = await resolveBrowseCountry(
      web: false,
      hasSavedCountry: browse.countryId != null,
      alreadyAsked: false,
      source: source,
    );
    expect(resolution.outcome, BrowseCountryOutcome.skip);
    expect(source.points, 0);
    expect(browse.countryCode, 'OM');

    final restored = BrowseCountryController(preferences);
    expect(restored.countryCode, 'OM');
    expect(restored.countryId, 'om');
  });

  test('web keeps manual selection and does not read the device', () async {
    final source = _FakeCountrySource()
      ..access = DeviceLocationAccess.notDetermined;
    final resolution = await resolveBrowseCountry(
      web: true,
      hasSavedCountry: false,
      alreadyAsked: false,
      source: source,
    );

    expect(resolution.outcome, BrowseCountryOutcome.chooseManually);
    expect(resolution.offerSettings, isFalse);
    expect(source.checks, 0);
    expect(source.requests, 0);
  });

  test('reverse geocoding wins and a missing result can use the GCC box', () {
    expect(
      browseCountryCode(geocodedCode: 'eg', latitude: 29.37, longitude: 47.98),
      'EG',
    );
    expect(
      browseCountryCode(geocodedCode: null, latitude: 25.20, longitude: 55.27),
      'AE',
    );
    expect(
      browseCountryCode(geocodedCode: null, latitude: 30.04, longitude: 31.24),
      isNull,
    );
  });

  testWidgets('English explains a country outside the GCC', (tester) async {
    await _openDialog(
      tester,
      const Locale('en'),
      prompt: BrowseCountryPrompt.outsideGcc,
    );
    expect(
      find.textContaining('ALSOOR currently supports Kuwait'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('browse-country-settings')), findsNothing);
    expect(find.text('Kuwait'), findsOneWidget);
    expect(find.text('Oman'), findsOneWidget);
  });

  testWidgets('Arabic explains a country outside the GCC', (tester) async {
    await _openDialog(
      tester,
      const Locale('ar'),
      prompt: BrowseCountryPrompt.outsideGcc,
    );
    expect(find.textContaining('يدعم السور حاليًا'), findsOneWidget);
    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('browse-country-dialog'))),
      ),
      TextDirection.rtl,
    );
    expect(find.text('الكويت'), findsOneWidget);
  });

  testWidgets('English denial can open Settings without closing the choice', (
    tester,
  ) async {
    final opened = <DeviceSettingsTarget>[];
    await _openDialog(
      tester,
      const Locale('en'),
      prompt: BrowseCountryPrompt.permissionOff,
      onOpenSettings: () => opened.add(DeviceSettingsTarget.application),
    );
    expect(find.text('Open Settings'), findsOneWidget);
    await tester.tap(find.byKey(const Key('browse-country-settings')));
    await tester.pump();
    expect(opened, [DeviceSettingsTarget.application]);
    expect(find.byKey(const Key('browse-country-dialog')), findsOneWidget);
  });

  testWidgets('Arabic denial offers Settings', (tester) async {
    await _openDialog(
      tester,
      const Locale('ar'),
      prompt: BrowseCountryPrompt.permissionOff,
      onOpenSettings: () {},
    );
    expect(find.text('فتح الإعدادات'), findsOneWidget);
  });

  testWidgets('the first launch selects Kuwait without a country dialog', (
    tester,
  ) async {
    final browse = BrowseCountryController(preferences);
    final refresh = ListingsRefresh();
    browse.addListener(refresh.changed);
    final source = _FakeCountrySource()
      ..access = DeviceLocationAccess.notDetermined
      ..afterRequest = DeviceLocationAccess.whenInUse
      ..point = (latitude: 29.37, longitude: 47.98)
      ..code = 'kw';

    await _pumpStartup(
      tester,
      preferences: preferences,
      browse: browse,
      refresh: refresh,
      source: source,
    );

    expect(find.byKey(const Key('browse-country-dialog')), findsNothing);
    expect(browse.countryCode, 'KW');
    expect(refresh.generation, 1);
    expect(source.requests, 0);
    expect(source.points, 0);
  });

  testWidgets('a saved country stays and location is never requested', (
    tester,
  ) async {
    await preferences.setString(BrowseCountryController.codeKey, 'QA');
    await preferences.setString(BrowseCountryController.idKey, 'qa');
    final browse = BrowseCountryController(preferences);
    final source = _FakeCountrySource()
      ..access = DeviceLocationAccess.notDetermined
      ..afterRequest = DeviceLocationAccess.denied;

    await _pumpStartup(
      tester,
      preferences: preferences,
      browse: browse,
      source: source,
    );

    expect(find.byKey(const Key('browse-country-dialog')), findsNothing);
    expect(find.byKey(const Key('account-country-dialog')), findsNothing);
    expect(browse.countryCode, 'KW');
    expect(source.requests, 0);
    expect(source.points, 0);
  });

  testWidgets('a signed-in country replaces the guest default', (tester) async {
    final browse = BrowseCountryController(preferences);
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada',
        username: 'ada',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
        countryId: 'sa',
      ),
    );
    addTearDown(auth.dispose);

    await _pumpStartup(
      tester,
      preferences: preferences,
      browse: browse,
      source: _FakeCountrySource(),
      authRepository: auth,
    );

    expect(find.byKey(const Key('account-country-dialog')), findsNothing);
    expect(browse.countryCode, 'KW');
    expect(browse.countryId, 'kw');
  });

  testWidgets('an account without a country is asked once', (tester) async {
    final browse = BrowseCountryController(preferences);
    final auth = _RememberCountry(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada',
        username: 'ada',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);

    await _pumpStartup(
      tester,
      preferences: preferences,
      browse: browse,
      source: _FakeCountrySource(),
      authRepository: auth,
    );

    expect(find.byKey(const Key('account-country-dialog')), findsNothing);
    expect(find.byKey(const Key('browse-country-dialog')), findsNothing);
    expect(auth.savedCountryId, 'kw');
    expect(browse.countryCode, 'KW');
  });
}

const _countries = [
  ListingCountry(id: 'kw', code: 'KW', nameEn: 'Kuwait', nameAr: 'الكويت'),
  ListingCountry(
    id: 'sa',
    code: 'SA',
    nameEn: 'Saudi Arabia',
    nameAr: 'السعودية',
  ),
  ListingCountry(
    id: 'ae',
    code: 'AE',
    nameEn: 'United Arab Emirates',
    nameAr: 'الإمارات',
  ),
  ListingCountry(id: 'qa', code: 'QA', nameEn: 'Qatar', nameAr: 'قطر'),
  ListingCountry(id: 'bh', code: 'BH', nameEn: 'Bahrain', nameAr: 'البحرين'),
  ListingCountry(id: 'om', code: 'OM', nameEn: 'Oman', nameAr: 'عُمان'),
];

class _FakeCountrySource implements DeviceCountrySource {
  DeviceLocationAccess access = DeviceLocationAccess.notDetermined;
  DeviceLocationAccess afterRequest = DeviceLocationAccess.denied;
  ({double latitude, double longitude})? point;
  String? code;
  var checks = 0;
  var requests = 0;
  var points = 0;

  @override
  Future<DeviceLocationAccess> currentAccess() async {
    checks += 1;
    return access;
  }

  @override
  Future<DeviceLocationAccess> requestWhenInUse() async {
    requests += 1;
    return afterRequest;
  }

  @override
  Future<({double latitude, double longitude})?> currentPoint() async {
    points += 1;
    return point;
  }

  @override
  Future<String?> countryCode(double latitude, double longitude) async => code;
}

class _RememberCountry extends RestoredSessionRepository {
  _RememberCountry({required super.profile});

  @override
  Future<UserProfile?> fetchOwnProfile() async {
    final saved = savedCountryId;
    if (saved == null) return profile;
    return profile.copyWith(countryId: saved);
  }
}

class _Countries extends UnavailableListingsRepository {
  @override
  Future<List<ListingCountry>> fetchCountries() async => _countries;
}

Future<void> _openDialog(
  WidgetTester tester,
  Locale locale, {
  required BrowseCountryPrompt prompt,
  VoidCallback? onOpenSettings,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('ar')],
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () {
              showDialog<void>(
                context: context,
                builder: (context) => BrowseCountryDialog(
                  countries: _countries,
                  prompt: prompt,
                  onOpenSettings: onOpenSettings,
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _pumpStartup(
  WidgetTester tester, {
  required SharedPreferences preferences,
  required BrowseCountryController browse,
  ListingsRefresh? refresh,
  required _FakeCountrySource source,
  AuthRepository? authRepository,
}) async {
  await tester.pumpWidget(
    AppScope(
      dependencies: AppDependencies(
        localeController: LocaleController(preferences),
        themeController: ThemeController(preferences),
        adsRepository: const EmptyAdsRepository(),
        listingsRefresh: refresh ?? ListingsRefresh(),
        authController: AuthController(
          authRepository ?? const UnconfiguredAuthRepository(),
        ),
        listingsRepository: _Countries(),
        accountRepository: const UnavailableAccountRepository(),
        chatRepository: const UnavailableChatRepository(),
        browseCountry: browse,
      ),
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('ar')],
        home: const StartupPermissions(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(source.requests, 0);
  expect(source.points, 0);
}
