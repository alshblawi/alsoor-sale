import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/chats/presentation/conversation_screen.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_chat_repository.dart';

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
    ownerId: 'user-2',
    description: 'Fresh Camry with service history',
  );

  RestoredSessionRepository session() {
    return RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada Lovelace',
        username: 'ada',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
      ),
    );
  }

  testWidgets('chat opens before the listing thread RPC finishes', (
    tester,
  ) async {
    final auth = session();
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(selfId: 'user-1')
      ..startListingDelay = const Duration(milliseconds: 800);

    await pumpApp(
      tester,
      authRepository: auth,
      chatRepository: chat,
      adsRepository: _Ads([listing]),
      initialLocation: AppRoutes.listingPath('ad-1'),
    );

    await tester.ensureVisible(find.byKey(const Key('listing-chat')));
    await tester.tap(find.byKey(const Key('listing-chat')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(ConversationScreen), findsOneWidget);
    expect(chat.startedListings, isEmpty);
    expect(chat.conversations, isEmpty);

    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    expect(chat.startedListings, ['ad-1']);
    expect(chat.conversations, hasLength(1));
  });

  testWidgets('repeated chat opens reuse one listing conversation', (
    tester,
  ) async {
    final auth = session();
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(selfId: 'user-1');

    await pumpApp(
      tester,
      authRepository: auth,
      chatRepository: chat,
      adsRepository: _Ads([listing]),
      initialLocation: AppRoutes.listingPath('ad-1'),
    );

    await tester.ensureVisible(find.byKey(const Key('listing-chat')));
    await tester.tap(find.byKey(const Key('listing-chat')));
    await tester.pumpAndSettle();
    expect(chat.startedListings, ['ad-1']);
    expect(chat.conversations, hasLength(1));
    expect(find.byType(ConversationScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('listing-chat')));
    await tester.tap(find.byKey(const Key('listing-chat')));
    await tester.pumpAndSettle();

    expect(chat.startedListings, ['ad-1', 'ad-1']);
    expect(chat.conversations, hasLength(1));
    expect(chat.conversations.single.id, 'listing-ad-1');
    expect(find.byType(ConversationScreen), findsOneWidget);
  });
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
