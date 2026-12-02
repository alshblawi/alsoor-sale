import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/di/app_scope.dart';
import 'package:foursale_pro/core/localization/generated/app_localizations.dart';
import 'package:foursale_pro/core/localization/locale_controller.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/core/theme/theme_controller.dart';
import 'package:foursale_pro/features/account/data/account_repository.dart';
import 'package:foursale_pro/features/ads/application/listings_refresh.dart';
import 'package:foursale_pro/features/ads/data/ads_repository.dart';
import 'package:foursale_pro/features/auth/application/auth_controller.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/chats/application/chat_inbox.dart';
import 'package:foursale_pro/features/chats/domain/chat_models.dart';
import 'package:foursale_pro/features/chats/presentation/conversation_screen.dart';
import 'package:foursale_pro/features/chats/presentation/live_support_prompts.dart';
import 'package:foursale_pro/features/listings/data/listings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_chat_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'a repeated client id does not store a second support message',
    () async {
      final chat = ScriptedChatRepository(selfId: 'user-1');
      chat.conversations.add(
        ChatSummary(
          id: 'support-thread',
          title: 'السور',
          updatedAt: DateTime.utc(2026, 11, 1),
          peerId: 'support-1',
        ),
      );
      const clientId = '11111111-1111-4111-8111-111111111111';
      final first = await chat.sendText(
        conversationId: 'support-thread',
        body: 'البائع ما يرد',
        clientMessageId: clientId,
      );
      final second = await chat.sendText(
        conversationId: 'support-thread',
        body: 'البائع ما يرد',
        clientMessageId: clientId,
      );
      expect(second.id, first.id);
      expect(chat.messages['support-thread'], [first]);
    },
  );

  test('only the support account can close, and history stays', () async {
    final user = ScriptedChatRepository(selfId: 'user-1');
    user.supportId = 'support-1';
    expect(
      () => user.closeSupportConversation('support-thread'),
      throwsA(
        isA<ChatFailure>().having(
          (error) => error.message,
          'message',
          'support_close_forbidden',
        ),
      ),
    );

    final agent = _agentChat(
      messages: [
        ChatMessage(
          id: 'problem',
          senderId: 'user-1',
          body: 'البائع ما يرد',
          createdAt: DateTime.utc(2026, 11, 1),
          mine: false,
        ),
      ],
    );
    final notice = await agent.closeSupportConversation('support-thread');
    expect(notice.body, liveSupportResolvedNotice);
    expect(agent.closedSupport, ['support-thread']);
    expect(agent.messages['support-thread']!.map((item) => item.body), [
      'البائع ما يرد',
      liveSupportResolvedNotice,
    ]);
    expect(
      () =>
          agent.sendText(conversationId: 'support-thread', body: 'بعد الإغلاق'),
      throwsA(
        isA<ChatFailure>().having(
          (error) => error.message,
          'message',
          'support_conversation_resolved',
        ),
      ),
    );
    expect(
      () => agent.closeSupportConversation('support-thread'),
      throwsA(isA<ChatFailure>()),
    );
  });

  test('the status migration keeps history and limits who can close', () {
    final sql = File(
      'supabase/migrations/20261113220000_support_conversation_status.sql',
    ).readAsStringSync();
    expect(sql, contains(liveSupportResolvedNotice));
    expect(sql, contains('support_close_forbidden'));
    expect(sql, contains('support_conversation_resolved'));
    expect(sql, contains('support_closed_by'));
    expect(sql, contains('support_closed_at'));
    expect(sql.toLowerCase(), isNot(contains('delete from public.messages')));
    expect(
      sql.toLowerCase(),
      isNot(contains('delete from public.conversations')),
    );
    expect(
      sql,
      contains('grant execute on function public.close_support_conversation'),
    );
    expect(sql, isNot(contains('grant update')));
  });

  testWidgets('the user sees a saved problem and a live reply', (tester) async {
    final chat = _userChat();
    await _pump(tester, chat: chat, userId: 'user-1');
    await _describeProblem(tester, 'البائع ما يرد');
    expect(find.textContaining('البائع ما يرد'), findsOneWidget);
    expect(find.textContaining('طلب تحويل للدعم المباشر'), findsOneWidget);
    expect(chat.messages['support-thread'], hasLength(1));
    expect(find.byKey(const Key('chat-send-retry')), findsNothing);
    expect(find.byKey(const Key('support-resolve')), findsNothing);

    chat.controllers['support-thread']!.add(
      ChatMessage(
        id: 'reply-1',
        senderId: 'support-1',
        body: 'تم الاستلام',
        createdAt: DateTime.utc(2026, 11, 2),
        mine: false,
        conversationId: 'support-thread',
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('تم الاستلام'), findsOneWidget);
    expect(chat.deletedIds, isEmpty);
  });

  testWidgets('a failed send stays unsent and explains the failure', (
    tester,
  ) async {
    final chat = _userChat()..failNextSend = true;
    await _pump(tester, chat: chat, userId: 'user-1');
    await _reachDescribe(tester);
    await tester.enterText(
      find.byKey(const Key('chat-message')),
      'البائع ما يرد',
    );
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(chat.messages['support-thread'], isEmpty);
    expect(
      find.text('تعذر إرسال الرسالة. لم تُحفظ، حاول مرة أخرى.'),
      findsOneWidget,
    );
    expect(find.textContaining('طلب تحويل للدعم المباشر'), findsNothing);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('chat-message')))
          .controller!
          .text,
      'البائع ما يرد',
    );
  });

  testWidgets('choosing the local solved reply removes the bottom box', (
    tester,
  ) async {
    final chat = _userChat();
    await _pump(tester, chat: chat, userId: 'user-1');
    await tester.tap(
      find.byKey(Key('live-support-${liveSupportOptions.first}')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('live-support-$liveSupportSolved')));
    await tester.pumpAndSettle();
    expect(find.text(liveSupportSolvedReply), findsOneWidget);
    expect(find.byKey(const Key('live-support-composer')), findsNothing);
    expect(find.byKey(const Key('chat-message')), findsNothing);
    expect(chat.messages['support-thread'], isEmpty);
  });

  testWidgets('reopening the chat keeps the same saved session', (
    tester,
  ) async {
    final saved = ChatMessage(
      id: 'problem',
      senderId: 'user-1',
      body: 'البائع ما يرد',
      createdAt: DateTime.utc(2026, 11, 1, 1),
      mine: true,
      conversationId: 'support-thread',
    );
    final chat = _userChat(messages: [saved]);
    await _pump(tester, chat: chat, userId: 'user-1');
    expect(find.text('البائع ما يرد'), findsOneWidget);
    expect(find.text(liveSupportWelcome), findsOneWidget);
    expect(
      find.byKey(Key('live-support-${liveSupportOptions.first}')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('chat-message')), findsNothing);

    await tester.tap(find.byKey(const Key('app-back')));
    await tester.pumpAndSettle();
    expect(chat.deletedIds, isEmpty);
    expect(chat.messages['support-thread'], [saved]);

    await tester.tap(find.byKey(const Key('reopen-support')));
    await tester.pumpAndSettle();
    expect(find.text('البائع ما يرد'), findsOneWidget);
    expect(find.text(liveSupportWelcome), findsOneWidget);
    expect(
      find.byKey(Key('live-support-${liveSupportOptions.first}')),
      findsOneWidget,
    );
    expect(chat.messages['support-thread'], [saved]);
    expect(chat.supportStarts, isEmpty);
  });

  testWidgets('the support agent closes the session and the user sees it', (
    tester,
  ) async {
    final saved = ChatMessage(
      id: 'problem',
      senderId: 'user-1',
      body: 'البائع ما يرد',
      createdAt: DateTime.utc(2026, 11, 1, 1),
      mine: false,
      conversationId: 'support-thread',
    );
    final chat = _agentChat(messages: [saved]);
    await _pump(tester, chat: chat, userId: 'support-1');
    expect(find.text('البائع ما يرد'), findsOneWidget);
    expect(find.byKey(const Key('support-resolve')), findsOneWidget);

    await tester.tap(find.byKey(const Key('support-resolve')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('support-resolve-confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('support-resolved')), findsOneWidget);
    expect(find.text(liveSupportResolvedNotice), findsOneWidget);
    expect(find.text('البائع ما يرد'), findsOneWidget);
    expect(find.byKey(const Key('chat-send')), findsNothing);
    expect(find.byKey(const Key('support-resolve')), findsNothing);
    expect(chat.closedSupport, ['support-thread']);
    expect(chat.messages['support-thread'], hasLength(2));
  });

  testWidgets('a resolved session stays closed for the user', (tester) async {
    final chat = _userChat(
      status: 'resolved',
      messages: [
        ChatMessage(
          id: 'problem',
          senderId: 'user-1',
          body: 'البائع ما يرد',
          createdAt: DateTime.utc(2026, 11, 1),
          mine: true,
        ),
        ChatMessage(
          id: 'notice',
          senderId: null,
          body: liveSupportResolvedNotice,
          createdAt: DateTime.utc(2026, 11, 1, 2),
          mine: false,
          kind: 'system',
        ),
      ],
    );
    await _pump(tester, chat: chat, userId: 'user-1');
    expect(find.text('البائع ما يرد'), findsOneWidget);
    expect(find.text(liveSupportResolvedNotice), findsOneWidget);
    expect(find.byKey(const Key('support-resolved')), findsOneWidget);
    expect(find.byKey(const Key('support-resolve')), findsNothing);
    expect(find.byKey(const Key('chat-send')), findsNothing);
  });
}

ScriptedChatRepository _userChat({
  List<ChatMessage> messages = const [],
  String? status,
}) {
  final chat = ScriptedChatRepository(
    selfId: 'user-1',
    conversations: [
      ChatSummary(
        id: 'support-thread',
        title: 'السور',
        updatedAt: DateTime.utc(2026, 11, 1),
        peerId: 'support-1',
        supportStatus: status,
      ),
    ],
    messages: {'support-thread': messages},
  );
  chat.supportId = 'support-1';
  return chat;
}

ScriptedChatRepository _agentChat({required List<ChatMessage> messages}) {
  final chat = ScriptedChatRepository(
    selfId: 'support-1',
    conversations: [
      ChatSummary(
        id: 'support-thread',
        title: 'Ada',
        updatedAt: DateTime.utc(2026, 11, 1),
        peerId: 'user-1',
        supportStatus: 'open',
      ),
    ],
    messages: {'support-thread': messages},
  );
  chat.supportId = 'support-1';
  return chat;
}

Future<void> _pump(
  WidgetTester tester, {
  required ScriptedChatRepository chat,
  required String userId,
}) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({
    'app.locale': 'ar',
    'app.theme': 'light',
  });
  final preferences = await SharedPreferences.getInstance();
  final repository = RestoredSessionRepository(
    profile: UserProfile(
      id: userId,
      displayName: 'Ada',
      username: 'ada',
      preferredLanguage: 'ar',
      status: 'active',
      suspendedUntil: null,
    ),
  );
  addTearDown(repository.dispose);
  final auth = AuthController(repository);
  addTearDown(auth.dispose);
  final inbox = ChatInbox(chat, auth);
  addTearDown(inbox.dispose);
  const locale = Locale('ar');
  await tester.pumpWidget(
    AppScope(
      dependencies: AppDependencies(
        localeController: LocaleController(preferences),
        themeController: ThemeController(preferences),
        adsRepository: const EmptyAdsRepository(),
        listingsRefresh: ListingsRefresh(),
        authController: auth,
        listingsRepository: const UnavailableListingsRepository(),
        accountRepository: const UnavailableAccountRepository(),
        chatRepository: chat,
      ),
      child: ChatInboxScope(
        inbox: inbox,
        child: MaterialApp(
          locale: locale,
          theme: AppTheme.light(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                key: const Key('reopen-support'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          const ConversationScreen(id: 'support-thread'),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('reopen-support')));
  await tester.pumpAndSettle();
}

Future<void> _reachDescribe(WidgetTester tester) async {
  await tester.tap(find.byKey(Key('live-support-${liveSupportOptions.first}')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('live-support-$liveSupportEscalate')));
  await tester.pumpAndSettle();
}

Future<void> _describeProblem(WidgetTester tester, String problem) async {
  await _reachDescribe(tester);
  await tester.enterText(find.byKey(const Key('chat-message')), problem);
  await tester.tap(find.byKey(const Key('chat-send')));
  await tester.pumpAndSettle();
}
