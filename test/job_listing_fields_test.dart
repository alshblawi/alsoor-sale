import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/l10n.dart';
import 'package:foursale_pro/core/theme/app_colors.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/listings/domain/catalog_fields.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/features/listings/presentation/job_language_field.dart';
import 'package:foursale_pro/features/listings/presentation/listing_phone_field.dart';

void main() {
  testWidgets('job languages offer three languages and a level for each', (
    tester,
  ) async {
    var stored = const ['english-intermediate', 'arabic-basic'];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('ar')],
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return JobLanguageField(
                stored: stored,
                enabled: true,
                onChanged: (next) => setState(() => stored = next),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Arabic'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('French'), findsOneWidget);
    expect(find.text('Hindi'), findsNothing);
    expect(find.text('Intermediate'), findsOneWidget);
    expect(find.text('Beginner'), findsOneWidget);

    await tester.tap(find.byKey(const Key('job-language-french')));
    await tester.pumpAndSettle();
    expect(stored, contains('french-beginner'));
    expect(stored, contains('arabic-basic'));
  });

  testWidgets('phone consent starts gray and turns blue only when chosen', (
    tester,
  ) async {
    var consent = false;
    final national = TextEditingController();
    addTearDown(national.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('ar')],
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return ListingPhoneField(
                dialCode: '+965',
                national: national,
                consent: consent,
                onConsent: (value) => setState(() => consent = value),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Switch control() => tester.widget<Switch>(find.byType(Switch));
    final track = Theme.of(
      tester.element(find.byType(Switch)),
    ).switchTheme.trackColor;
    expect(control().value, isFalse);
    expect(track?.resolve({}), AppColors.controlInactive);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(consent, isTrue);
    expect(
      track?.resolve({WidgetState.selected}),
      AppColors.controlActive,
    );
  });

  test('languages and nationality stay off unrelated categories', () {
    final furniture = expandedCategoryCatalog(
      'furniture-living',
    )!.map((field) => field.key);
    expect(furniture, isNot(contains('languages')));
    expect(furniture, isNot(contains('nationality')));
    final seeker = expandedCategoryCatalog(jobSeekerSlug)!;
    expect(seeker.map((field) => field.key), contains('nationality_choice'));
    expect(
      seeker.map((field) => field.key),
      isNot(contains('nationality_privacy')),
    );
    expect(
      seeker.firstWhere((field) => field.key == 'nationality_choice').type,
      ListingAttributeType.text,
    );
  });
}
