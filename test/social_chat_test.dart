import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/account/domain/account_models.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/chats/data/chat_rows.dart';
import 'package:foursale_pro/features/chats/domain/chat_models.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_account_repository.dart';
import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_chat_repository.dart';

void main() {
  test('simultaneous opens share one conversation', () async {
    final chat = ScriptedChatRepository(selfId: 'user-1');
    final opened = await Future.wait([
      chat.startDirectChat(userId: 'user-2'),
      chat.startDirectChat(userId: 'user-2'),
    ]);

    expect(opened, ['direct-user-2', 'direct-user-2']);
    expect(chat.conversations, hasLength(1));
  });

  test('each listing keeps its own conversation with the same seller', () async {
    final chat = ScriptedChatRepository(selfId: 'user-1');
    final first = await chat.startListingChat('listing-a');
    final again = await chat.startListingChat('listing-a');
    final other = await chat.startListingChat('listing-b');

    expect(again, first);
    expect(other, isNot(first));
    expect(chat.conversations, hasLength(2));
    expect(
      chat.conversations.map((item) => item.listingId).toSet(),
      {'listing-a', 'listing-b'},
    );
  });

  test(
    'a second direct chat reuses the conversation and self is refused',
    () async {
      final chat = ScriptedChatRepository(selfId: 'user-1');

      final first = await chat.startDirectChat(userId: 'user-2');
      final second = await chat.startDirectChat(userId: 'user-2');

      expect(first, second);
      expect(chat.conversations, hasLength(1));
      expect(
        chat.startDirectChat(userId: 'user-1'),
        throwsA(isA<ChatFailure>()),
      );
      expect(
        chat.startDirectChat(companyId: 'company-1'),
        completion(isNot(first)),
      );
    },
  );

  test('attachment messages stay visible', () {
    final message = parseChatMessage({
      'id': 'message-1',
      'sender_id': 'user-2',
      'kind': 'image',
      'body': '',
      'created_at': '2026-01-01T00:00:00Z',
    }, currentUserId: 'user-1');

    expect(message?.kind, 'image');
    expect(message?.display('Attachment'), 'Attachment');
    expect(
      parseChatMessage({
        'id': 'message-2',
        'kind': 'text',
        'body': '',
        'deleted_at': '2026-01-01T00:00:00Z',
      }, currentUserId: 'user-1'),
      isNull,
    );
  });

  testWidgets('terms explain the listing rules', (tester) async {
    await pumpApp(tester, initialLocation: AppRoutes.terms);
    expect(
      find.textContaining('does not expire because of its age'),
      findsOneWidget,
    );
    expect(find.textContaining('not limited by account type'), findsOneWidget);
    expect(find.textContaining('Technical support'), findsOneWidget);
  });

  testWidgets('Arabic privacy policy follows the dark right-to-left layout', (
    tester,
  ) async {
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar', 'app.theme': 'dark'},
      initialLocation: AppRoutes.privacy,
    );
    expect(find.textContaining('14 days'), findsOneWidget);
    expect(find.textContaining('Technical support'), findsWidgets);
    expect(
      Directionality.of(tester.element(find.textContaining('14 days'))),
      TextDirection.ltr,
    );
    expect(
      Directionality.of(tester.element(find.text('سياسة الخصوصية'))),
      TextDirection.rtl,
    );
    expect(
      Theme.of(tester.element(find.textContaining('14 days'))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('a guest must sign in before chatting with a seller', (
    tester,
  ) async {
    await pumpApp(
      tester,
      adsRepository: _Ads([_listing]),
      accountRepository: _account(),
      initialLocation: AppRoutes.listingPath('ad-1'),
    );

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsWidgets);
    expect(find.byKey(const Key('chat-message')), findsNothing);
  });

  testWidgets('follow and direct chat do not require following first', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = _account();
    final chat = ScriptedChatRepository(selfId: 'user-1');

    await pumpApp(
      tester,
      size: const Size(390, 844),
      authRepository: auth,
      accountRepository: account,
      chatRepository: chat,
      adsRepository: _Ads([_listing]),
      initialLocation: AppRoutes.sellerPath('user-2'),
    );

    expect(find.text('View seller profile'), findsNothing);
    expect(find.text('2 followers'), findsOneWidget);
    expect(find.byKey(const Key('seller-follow')), findsOneWidget);

    await tester.tap(find.byKey(const Key('seller-follow')));
    await tester.pumpAndSettle();
    expect(find.text('Unfollow'), findsOneWidget);
    expect(find.text('3 followers'), findsOneWidget);
    expect(account.followChanges.single.userId, 'user-2');

    await tester.tap(find.byKey(const Key('seller-chat')));
    await tester.pumpAndSettle();
    expect(chat.startedDirect.single.userId, 'user-2');
    expect(find.byKey(const Key('chat-message')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('chat-message')), 'Hello');
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pumpAndSettle();
    expect(chat.messages['direct-user-2']?.single.body, 'Hello');
    expect(find.text('Hello'), findsOneWidget);

    final again = await chat.startDirectChat(userId: 'user-2');
    expect(again, 'direct-user-2');
    expect(chat.conversations, hasLength(1));
  });

  testWidgets('a listing chat opens the seller conversation', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(selfId: 'user-1');

    await pumpApp(
      tester,
      authRepository: auth,
      chatRepository: chat,
      adsRepository: _Ads([_listing]),
      initialLocation: AppRoutes.listingPath('ad-1'),
    );

    await tester.ensureVisible(find.text('Chat'));
    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();

    expect(chat.startedListings, ['ad-1']);
    expect(chat.startedDirect, isEmpty);
    final again = await chat.startListingChat('ad-1');
    expect(again, 'listing-ad-1');
    expect(chat.conversations, hasLength(1));
    expect(chat.conversations.single.listingId, 'ad-1');
    expect(chat.messages['listing-ad-1'], isEmpty);
  });

  testWidgets('a company listing opens the company conversation', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(selfId: 'user-1');
    final listing = Ad(
      id: 'ad-co',
      title: 'Showroom car',
      price: 9000,
      currency: 'KWD',
      cityEn: 'Capital',
      cityAr: 'العاصمة',
      category: AdCategory.vehicles,
      createdAt: DateTime.utc(2026, 1, 1),
      sellerName: 'Gulf Motors',
      ownerId: 'owner-9',
      companyId: 'company-1',
    );

    await pumpApp(
      tester,
      authRepository: auth,
      chatRepository: chat,
      adsRepository: _Ads([listing]),
      initialLocation: AppRoutes.listingPath('ad-co'),
    );

    await tester.ensureVisible(find.text('Chat'));
    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();

    expect(chat.startedListings, ['ad-co']);
    expect(chat.startedDirect, isEmpty);
    expect(chat.conversations.single.id, 'listing-ad-co');
    expect(chat.conversations.single.listingId, 'ad-co');
  });

  testWidgets('the draft stays above the keyboard', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(selfId: 'user-1');
    await pumpApp(
      tester,
      size: const Size(390, 844),
      authRepository: auth,
      chatRepository: chat,
      adsRepository: _Ads([_listing]),
      initialLocation: AppRoutes.listingPath('ad-1'),
    );
    await tester.ensureVisible(find.text('Chat'));
    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('chat-message')), 'Draft');
    tester.view.viewInsets = FakeViewPadding(
      bottom: 320 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();

    final field = tester.getRect(find.byKey(const Key('chat-message')));
    final send = tester.getRect(find.byKey(const Key('chat-send')));
    final height =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(field.bottom, lessThan(height - 300));
    expect(send.bottom, lessThan(height - 300));
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('chat-message')))
          .controller
          ?.text,
      'Draft',
    );
  });

  testWidgets('the first send appears in the thread and in Chats', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(selfId: 'user-1');
    await pumpApp(
      tester,
      size: const Size(390, 844),
      authRepository: auth,
      chatRepository: chat,
      adsRepository: _Ads([_listing]),
      initialLocation: AppRoutes.listingPath('ad-1'),
    );
    await tester.ensureVisible(find.text('Chat'));
    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('chat-message')), 'Hello');
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pump();
    expect(find.text('Hello'), findsOneWidget);
    expect(chat.messages['listing-ad-1'], hasLength(1));

    await tester.tap(find.byKey(const Key('app-back')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('app-back')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chats'));
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsWidgets);
    expect(find.text('Listing'), findsOneWidget);
  });

  testWidgets('a failed send retries once', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(selfId: 'user-1')..failNextSend = true;
    await pumpApp(
      tester,
      size: const Size(390, 844),
      authRepository: auth,
      chatRepository: chat,
      adsRepository: _Ads([_listing]),
      initialLocation: AppRoutes.listingPath('ad-1'),
    );
    await tester.ensureVisible(find.text('Chat'));
    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('chat-message')), 'Hello');
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pump();
    expect(find.byKey(const Key('chat-send-retry')), findsOneWidget);
    expect(chat.messages['listing-ad-1'] ?? const [], isEmpty);

    await tester.tap(find.byKey(const Key('chat-send-retry')));
    await tester.pump();
    expect(chat.messages['listing-ad-1'], hasLength(1));
    expect(find.text('Hello'), findsOneWidget);
    expect(find.byKey(const Key('chat-send-retry')), findsNothing);
  });

  testWidgets('your own profile has no follow or chat button', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      userProfiles: {
        'user-1': const PublicProfile(
          id: 'user-1',
          name: 'Ada Lovelace',
          alternateName: null,
          bio: '',
          followerCount: 4,
          isCompany: false,
          isFollowing: false,
        ),
      },
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.sellerPath('user-1'),
    );

    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.text('4 followers'), findsOneWidget);
    expect(find.byKey(const Key('seller-follow')), findsNothing);
    expect(find.byKey(const Key('seller-chat')), findsNothing);
  });

  testWidgets('an approved company can be followed', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      companyProfiles: {
        'company-1': const PublicProfile(
          id: 'company-1',
          name: 'Gulf Motors',
          alternateName: 'محركات الخليج',
          bio: 'Cars',
          followerCount: 8,
          isCompany: true,
          isFollowing: false,
          ownerId: 'owner-9',
        ),
      },
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.companyPath('company-1'),
    );

    await tester.tap(find.byKey(const Key('seller-follow')));
    await tester.pumpAndSettle();

    expect(account.followChanges.single.companyId, 'company-1');
    expect(find.text('9 followers'), findsOneWidget);
    expect(find.byKey(const Key('seller-chat')), findsOneWidget);
  });

  testWidgets('a seller profile shows the avatar, listings, and follow state', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      userProfiles: {
        'user-2': const PublicProfile(
          id: 'user-2',
          name: 'Noura',
          alternateName: null,
          bio: 'Cars',
          followerCount: 2,
          isCompany: false,
          isFollowing: true,
          listings: [SellerListing(id: 'ad-9', title: 'Blue Camry', price: 15)],
        ),
      },
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.sellerPath('user-2'),
    );

    expect(find.byKey(const Key('seller-avatar')), findsOneWidget);
    expect(find.text('Noura'), findsOneWidget);
    expect(find.text('2 followers'), findsOneWidget);
    expect(find.text('Unfollow'), findsOneWidget);
    expect(find.text('Blue Camry'), findsOneWidget);
    expect(find.text('Listings'), findsOneWidget);
  });
}

final _listing = Ad(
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
);

ScriptedAccountRepository _account() {
  return ScriptedAccountRepository(
    userProfiles: {
      'user-2': const PublicProfile(
        id: 'user-2',
        name: 'Noura',
        alternateName: null,
        bio: 'Seller',
        followerCount: 2,
        isCompany: false,
        isFollowing: false,
      ),
    },
  );
}

RestoredSessionRepository _session() {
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
