import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/theme/app_tokens.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/ads/presentation/listing_contact_section.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';

void main() {
  final listing = Ad(
    id: 'ad-1',
    title: 'Blue Camry',
    price: 1500,
    currency: 'KWD',
    cityEn: 'Capital',
    cityAr: 'العاصمة',
    category: AdCategory.vehicles,
    createdAt: DateTime.utc(2026, 1, 1),
    sellerName: 'Noura',
    contactPhone: '+96550001122',
    ownerId: 'user-2',
  );

  Future<void> openListing(
    WidgetTester tester, {
    required Size size,
    Map<String, Object> preferences = const {},
  }) {
    return pumpApp(
      tester,
      size: size,
      preferences: preferences,
      adsRepository: _Ads([listing]),
      initialLocation: AppRoutes.listingPath('ad-1'),
    );
  }

  testWidgets('seller actions fit in two rows on a narrow phone', (
    tester,
  ) async {
    await openListing(tester, size: const Size(320, 700));
    _expectActionRows(tester, const Size(320, 700));
    expect(_label(tester, 'Call').didExceedMaxLines, isFalse);
    expect(find.text('View seller profile'), findsNothing);
    expect(
      tester.getTopLeft(find.byIcon(Icons.call_outlined)).dx,
      lessThan(tester.getTopLeft(find.text('Call')).dx),
    );
  });

  testWidgets('seller actions stay in two rows on a wide phone', (
    tester,
  ) async {
    await openListing(tester, size: const Size(430, 932));
    _expectActionRows(tester, const Size(430, 932));
  });

  testWidgets('Arabic seller actions stay full labels and start on the right', (
    tester,
  ) async {
    await openListing(
      tester,
      size: const Size(320, 700),
      preferences: const {'app.locale': 'ar'},
    );

    _expectActionRows(tester, const Size(320, 700));
    expect(_label(tester, 'اتصال').didExceedMaxLines, isFalse);
    expect(_label(tester, 'واتساب').didExceedMaxLines, isFalse);
    expect(_label(tester, 'محادثة').didExceedMaxLines, isFalse);
    expect(find.text('عرض ملف البائع'), findsNothing);
    expect(
      Directionality.of(tester.element(find.byKey(const Key('listing-call')))),
      TextDirection.rtl,
    );
    expect(
      tester.getTopLeft(find.byIcon(Icons.call_outlined)).dx,
      greaterThan(tester.getTopLeft(find.text('اتصال')).dx),
    );
  });
}

void _expectActionRows(WidgetTester tester, Size size) {
  const keys = [
    Key('listing-call'),
    Key('listing-whatsapp'),
    Key('listing-chat'),
    Key('listing-share'),
  ];
  final column = tester.getSize(
    find.byKey(const Key('listing-seller-actions')),
  );
  expect(column.width, greaterThan(size.width * 0.7));

  final rects = <Rect>[];
  for (final key in keys) {
    final rect = tester.getRect(find.byKey(key));
    rects.add(rect);
    expect(rect.width, closeTo((column.width - AppSpacing.sm) / 2, 0.5));
    expect(rect.height, 50);
    final button = tester.widget<ButtonStyleButton>(
      find.descendant(
        of: find.byKey(key),
        matching: find.byWidgetPredicate(
          (widget) => widget is ButtonStyleButton,
        ),
        matchRoot: true,
      ),
    );
    final shape = button.style?.shape?.resolve(const <WidgetState>{});
    expect(shape, isA<RoundedRectangleBorder>());
    expect((shape! as RoundedRectangleBorder).borderRadius, AppRadii.mdAll);
    expect(button.onPressed, isNotNull);
  }
  final [call, whatsapp, chat, share] = rects;
  expect(call.top, whatsapp.top);
  expect(chat.top, share.top);
  expect(chat.top, closeTo(call.bottom + AppSpacing.sm, 0.5));
  expect(call.left, chat.left);
  expect(whatsapp.left, share.left);

  expect(find.byIcon(Icons.call_outlined), findsOneWidget);
  expect(find.byKey(const Key('listing-request-delivery')), findsNothing);
  expect(find.text('Request Delivery'), findsNothing);
  expect(find.byType(WhatsAppMark), findsOneWidget);
  expect(find.byIcon(Icons.chat_outlined), findsNothing);
  expect(find.byIcon(Icons.forum_outlined), findsOneWidget);
  expect(find.byKey(const Key('listing-view-seller')), findsNothing);
  expect(find.byIcon(Icons.person_outline), findsNothing);
  expect(tester.takeException(), isNull);
}

RenderParagraph _label(WidgetTester tester, String text) {
  return tester.renderObject<RenderParagraph>(find.text(text));
}

class _Ads implements AdsRepository {
  const _Ads(this.ads);

  final List<Ad> ads;

  @override
  Future<List<Ad>> fetchNewest({int limit = 20}) async => ads;

  @override
  Future<List<Ad>> fetchRecommended({int limit = 20}) async => ads;

  @override
  Future<List<Ad>> fetchByCategory(
    AdCategory category, {
    String? subcategorySlug,
  }) async => ads;

  @override
  Future<List<Ad>> search(String query) async => ads;

  @override
  Future<Ad?> fetchById(String id) async => ads.single;

  @override
  Future<void> startChat(String listingId) async {}
}
