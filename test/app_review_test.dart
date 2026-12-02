import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/account/application/app_review.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';

void main() {
  test('rejects missing, bundle, and placeholder store ids', () {
    expect(validAppleAppStoreId(null), isNull);
    expect(validAppleAppStoreId(''), isNull);
    expect(validAppleAppStoreId('com.alsoor.app'), isNull);
    expect(validAppleAppStoreId('123'), isNull);
    expect(validAppleAppStoreId('id123456789'), isNull);
    expect(validAppleAppStoreId(' 123456789 '), '123456789');
  });

  test('review page uses the numeric id and the write-review action', () {
    expect(
      appleReviewUri('123456789').toString(),
      'https://apps.apple.com/app/id123456789?action=write-review',
    );
    expect(() => appleReviewUri('com.alsoor.app'), throwsArgumentError);
  });

  test(
    'native review is preferred and the store stays closed without an id',
    () {
      expect(
        chooseAppReviewAction(
          platform: AppReviewPlatform.ios,
          nativeAvailable: true,
          appStoreId: '123456789',
        ).action,
        AppReviewAction.requestNative,
      );
      expect(
        chooseAppReviewAction(
          platform: AppReviewPlatform.ios,
          nativeAvailable: false,
        ).action,
        AppReviewAction.none,
      );
      expect(
        chooseAppReviewAction(
          platform: AppReviewPlatform.android,
          nativeAvailable: false,
          appStoreId: '123456789',
        ).action,
        AppReviewAction.none,
      );
      expect(
        chooseAppReviewAction(
          platform: AppReviewPlatform.android,
          nativeAvailable: true,
        ).action,
        AppReviewAction.requestNative,
      );
    },
  );

  test(
    'the store page opens only for a valid id when native review is unavailable',
    () {
      final ios = chooseAppReviewAction(
        platform: AppReviewPlatform.ios,
        nativeAvailable: false,
        appStoreId: '123456789',
      );
      final web = chooseAppReviewAction(
        platform: AppReviewPlatform.other,
        nativeAvailable: false,
        appStoreId: '123456789',
      );

      expect(ios.action, AppReviewAction.openIosStore);
      expect(ios.appStoreId, '123456789');
      expect(web.action, AppReviewAction.openIosStore);
      expect(
        chooseAppReviewAction(
          platform: AppReviewPlatform.other,
          nativeAvailable: false,
          appStoreId: 'not-an-id',
        ).action,
        AppReviewAction.none,
      );
    },
  );

  test('a remote id is used and a failed lookup does not invent one', () async {
    expect(await resolveAppStoreId(() async => '123456789'), '123456789');
    expect(await resolveAppStoreId(() async => 'com.alsoor.app'), isNull);
    expect(
      await resolveAppStoreId(() async => throw StateError('missing')),
      isNull,
    );
    expect(await resolveAppStoreId(null), isNull);
  });

  test(
    'request uses the native dialog and does not open the store beside it',
    () async {
      final opened = <String>[];
      var requested = 0;
      final choice = await requestAppReview(
        platform: AppReviewPlatform.ios,
        readStoreId: () async => '123456789',
        isNativeAvailable: () async => true,
        requestNative: () async => requested++,
        openStore: (id) async => opened.add(id),
      );

      expect(choice.action, AppReviewAction.requestNative);
      expect(requested, 1);
      expect(opened, isEmpty);
    },
  );

  test(
    'request opens nothing when Apple is unavailable and no id is configured',
    () async {
      final opened = <String>[];
      var requested = 0;
      final choice = await requestAppReview(
        platform: AppReviewPlatform.ios,
        isNativeAvailable: () async => false,
        requestNative: () async => requested++,
        openStore: (id) async => opened.add(id),
      );

      expect(choice.action, AppReviewAction.none);
      expect(requested, 0);
      expect(opened, isEmpty);
    },
  );

  test(
    'request opens the review page when a real id is the only option',
    () async {
      final opened = <String>[];
      final choice = await requestAppReview(
        platform: AppReviewPlatform.ios,
        readStoreId: () async => '123456789',
        isNativeAvailable: () async => false,
        requestNative: () async {},
        openStore: (id) async => opened.add(id),
      );

      expect(choice.action, AppReviewAction.openIosStore);
      expect(opened, ['123456789']);
    },
  );

  testWidgets('settings shows Rate App with a star in English and Arabic', (
    tester,
  ) async {
    await pumpApp(tester, initialLocation: AppRoutes.menuSettings);

    expect(find.text('Rate App'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('rate-app')),
        matching: find.byIcon(Icons.star_rounded),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('rate-app')));
    await tester.pump();
    expect(find.text('Rate App'), findsOneWidget);
  });

  testWidgets('Arabic settings shows the rating option with a star', (
    tester,
  ) async {
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar'},
      initialLocation: AppRoutes.menuSettings,
    );

    expect(find.text('قيّم التطبيق'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('rate-app')),
        matching: find.byIcon(Icons.star_rounded),
      ),
      findsOneWidget,
    );
  });
}
