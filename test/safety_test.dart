import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/ads/domain/ad.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/chats/domain/chat_models.dart';
import 'package:foursale_pro/features/safety/data/safety_repository.dart';
import 'package:foursale_pro/features/safety/domain/safety_models.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_chat_repository.dart';

void main() {
  final ad = Ad(
    id: 'ad-1',
    title: 'Bicycle',
    price: 10,
    currency: 'KWD',
    cityEn: 'Kuwait City',
    cityAr: 'الكويت',
    category: AdCategory.vehicles,
    createdAt: DateTime.utc(2026, 11, 9),
    ownerId: 'seller-1',
  );

  test(
    'a repeated block stays blocked and the other block still closes chat',
    () async {
      final chat = ScriptedChatRepository(
        selfId: 'user-1',
        blockedBy: {'user-2'},
        conversations: [
          ChatSummary(
            id: 'direct',
            title: 'Noura',
            updatedAt: DateTime.utc(2026, 11, 9),
            peerId: 'user-2',
          ),
        ],
      );
      await chat.blockUser('user-2');
      await chat.blockUser('user-2');
      expect(chat.blockAttempts, ['user-2', 'user-2']);
      expect(chat.blockedIds, {'user-2'});
      expect((await chat.blockState('user-2')).messagingClosed, isTrue);
      await chat.unblockUser('user-2');
      final state = await chat.blockState('user-2');
      expect(state.blockedByMe, isFalse);
      expect(state.messagingClosed, isTrue);
      expect(
        chat.sendText(conversationId: 'direct', body: 'hello'),
        throwsA(isA<ChatFailure>()),
      );
      expect(
        chat.startDirectChat(userId: 'user-2'),
        throwsA(isA<ChatFailure>()),
      );
      expect(chat.blockUser('user-1'), throwsA(isA<ChatFailure>()));
    },
  );

  testWidgets(
    'a guest report returns to the listing after sign-in is offered',
    (tester) async {
      await pumpApp(
        tester,
        adsRepository: _OneAdRepository(ad),
        initialLocation: AppRoutes.listingPath(ad.id),
      );
      expect(
        find.byKey(const Key('listing-share')).hitTestable(),
        findsOneWidget,
      );
      expect(find.byKey(const Key('listing-menu')), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('listing-report')));
      await tester.tap(find.byKey(const Key('listing-report')));
      await tester.pumpAndSettle();
      expect(find.text('Sign in to report'), findsOneWidget);
      await tester.tap(find.byKey(const Key('report-sign-in')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
    },
  );

  testWidgets('a signed-in user reports a listing and can retry a failure', (
    tester,
  ) async {
    final safety = _ScriptedSafetyRepository();
    await pumpApp(
      tester,
      authRepository: _signedIn(),
      adsRepository: _OneAdRepository(ad),
      safetyRepository: safety,
      initialLocation: AppRoutes.listingPath(ad.id),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('listing-report')));
    await tester.tap(find.byKey(const Key('listing-report')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('report-reason-fraud')));
    await tester.enterText(
      find.byKey(const Key('report-details')),
      'Wrong photo',
    );
    safety.failNext = true;
    await tester.tap(find.byKey(const Key('report-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('report-error')), findsOneWidget);
    await tester.tap(find.byKey(const Key('report-submit')));
    await tester.pumpAndSettle();
    expect(safety.reports, hasLength(1));
    expect(safety.reports.single.kind, ReportKind.listing);
    expect(safety.reports.single.reason, 'fraud');
    expect(safety.reports.single.details, 'Wrong photo');
    expect(
      find.text('Report sent. A moderator can review it.'),
      findsOneWidget,
    );
  });

  testWidgets('a conversation can report the other person', (tester) async {
    final safety = _ScriptedSafetyRepository();
    await pumpApp(
      tester,
      authRepository: _signedIn(),
      chatRepository: ScriptedChatRepository(
        selfId: 'user-1',
        conversations: [
          ChatSummary(
            id: 'direct',
            title: 'Noura',
            updatedAt: DateTime.utc(2026, 11, 9),
            peerId: 'user-2',
            preview: 'Hello',
          ),
        ],
        messages: {
          'direct': [
            ChatMessage(
              id: 'm1',
              senderId: 'user-2',
              body: 'Hello',
              createdAt: DateTime.utc(2026, 11, 9),
              mine: false,
            ),
          ],
        },
      ),
      safetyRepository: safety,
      initialLocation: AppRoutes.conversationPath('direct'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-report')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('report-reason-harassment')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('report-submit')));
    await tester.pumpAndSettle();
    expect(safety.reports.single.kind, ReportKind.user);
    expect(safety.reports.single.targetId, 'user-2');
    expect(find.text('Hello'), findsOneWidget);
  });

  testWidgets(
    'the other person\'s block closes the composer and keeps history',
    (tester) async {
      await pumpApp(
        tester,
        authRepository: _signedIn(),
        chatRepository: ScriptedChatRepository(
          selfId: 'user-1',
          blockedBy: {'user-2'},
          conversations: [
            ChatSummary(
              id: 'direct',
              title: 'Noura',
              updatedAt: DateTime.utc(2026, 11, 9),
              peerId: 'user-2',
            ),
          ],
          messages: {
            'direct': [
              ChatMessage(
                id: 'm1',
                senderId: 'user-2',
                body: 'Earlier message',
                createdAt: DateTime.utc(2026, 11, 9),
                mine: false,
              ),
            ],
          },
        ),
        initialLocation: AppRoutes.conversationPath('direct'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Earlier message'), findsOneWidget);
      expect(find.byKey(const Key('chat-messaging-closed')), findsOneWidget);
      expect(find.byKey(const Key('chat-message')), findsNothing);
    },
  );

  testWidgets('blocked users can be unblocked from the account screen', (
    tester,
  ) async {
    final chat = ScriptedChatRepository(
      selfId: 'user-1',
      blockedIds: {'user-2'},
      people: const [ChatPerson(id: 'user-2', name: 'Noura')],
    );
    await pumpApp(
      tester,
      authRepository: _signedIn(),
      chatRepository: chat,
      initialLocation: AppRoutes.profile,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-row-blocked')));
    await tester.pumpAndSettle();
    expect(find.text('Noura'), findsOneWidget);
    await tester.tap(find.byKey(const Key('blocked-unblock-user-2')));
    await tester.pumpAndSettle();
    expect(chat.blockedIds, isEmpty);
    expect(find.text('You have not blocked anyone.'), findsWidgets);
  });
}

RestoredSessionRepository _signedIn() {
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
  return auth;
}

class _OneAdRepository implements AdsRepository {
  const _OneAdRepository(this.ad);

  final Ad ad;

  @override
  Future<List<Ad>> fetchNewest({int limit = 20}) async => const [];

  @override
  Future<List<Ad>> fetchRecommended({int limit = 20}) async => const [];

  @override
  Future<List<Ad>> fetchByCategory(
    AdCategory category, {
    String? subcategorySlug,
  }) async => const [];

  @override
  Future<List<Ad>> search(String query) async => const [];

  @override
  Future<Ad?> fetchById(String id) async => id == ad.id ? ad : null;

  @override
  Future<void> startChat(String listingId) async {}
}

class _ScriptedSafetyRepository implements SafetyRepository {
  final reports = <SafetyReport>[];
  var failNext = false;

  @override
  Future<ReportOutcome> submitReport(SafetyReport report) async {
    if (failNext) {
      failNext = false;
      throw const SafetyFailure('network');
    }
    reports.add(report);
    return ReportOutcome.submitted;
  }
}
