import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/auth/application/auth_controller.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/chats/application/chat_inbox.dart';
import 'package:foursale_pro/features/chats/domain/chat_models.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_chat_repository.dart';

void main() {
  test('delivery does not count as read, and a stale heartbeat is offline', () {
    final sentAt = DateTime.utc(2026, 1, 2, 12);

    expect(messageReceipt(createdAt: sentAt), MessageReceipt.sent);
    expect(
      messageReceipt(
        createdAt: sentAt,
        deliveredAt: sentAt.add(const Duration(minutes: 1)),
      ),
      MessageReceipt.delivered,
    );
    expect(
      messageReceipt(
        createdAt: sentAt,
        deliveredAt: sentAt.add(const Duration(minutes: 1)),
        readAt: sentAt.subtract(const Duration(minutes: 1)),
      ),
      MessageReceipt.delivered,
    );
    expect(
      messageReceipt(
        createdAt: sentAt,
        deliveredAt: sentAt.add(const Duration(minutes: 1)),
        readAt: sentAt.add(const Duration(minutes: 2)),
      ),
      MessageReceipt.read,
    );

    final now = DateTime.utc(2026, 3, 1, 12);
    expect(
      presenceIsFresh(
        tracked: true,
        beatAt: now.subtract(const Duration(seconds: 10)),
        now: now,
      ),
      isTrue,
    );
    expect(
      presenceIsFresh(
        tracked: true,
        beatAt: now.subtract(const Duration(seconds: 31)),
        now: now,
      ),
      isFalse,
    );
    expect(presenceIsFresh(tracked: false, beatAt: now, now: now), isFalse);
    expect(
      presenceIsFresh(
        tracked: true,
        beatAt: now.add(const Duration(seconds: 5)),
        now: now,
      ),
      isTrue,
    );
    expect(
      presenceIsFresh(
        tracked: true,
        beatAt: now.add(const Duration(minutes: 3)),
        now: now,
      ),
      isFalse,
    );
  });

  test(
    'search skips the signed-in user and a block refuses a new chat',
    () async {
      final chat = ScriptedChatRepository(
        selfId: 'user-1',
        people: const [
          ChatPerson(id: 'user-1', name: 'Ada'),
          ChatPerson(id: 'user-2', name: 'Noura'),
        ],
        blockedIds: {'user-3'},
      );

      final found = await chat.searchUsers('nou');
      expect(found.map((person) => person.id), ['user-2']);
      expect(await chat.searchUsers('Ada'), isEmpty);

      final first = await chat.startDirectChat(userId: 'user-2');
      final second = await chat.startDirectChat(userId: 'user-2');
      expect(second, first);
      expect(chat.conversations, hasLength(1));
      expect(
        chat.startDirectChat(userId: 'user-3'),
        throwsA(
          isA<ChatFailure>().having(
            (failure) => failure.unavailable,
            'unavailable',
            isTrue,
          ),
        ),
      );
    },
  );

  testWidgets('unread chats are marked and read chats are not', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(
      selfId: 'user-1',
      conversations: [
        ChatSummary(
          id: 'unread',
          title: 'Noura',
          updatedAt: DateTime.utc(2026, 2, 2),
          unreadCount: 3,
          peerId: 'user-2',
        ),
        ChatSummary(
          id: 'read',
          title: 'Hadi',
          updatedAt: DateTime.utc(2026, 2, 1),
          peerId: 'user-3',
        ),
      ],
      presence: const {'user-2': UserPresenceView(online: true)},
    );

    await pumpApp(
      tester,
      authRepository: auth,
      chatRepository: chat,
      initialLocation: AppRoutes.chats,
    );

    expect(find.byKey(const Key('chats-screen')), findsOneWidget);
    expect(find.byKey(const Key('chat-unread-unread')), findsOneWidget);
    expect(find.text('3'), findsWidgets);
    expect(find.byType(Badge), findsWidgets);
    expect(find.byKey(const Key('chat-unread-read')), findsNothing);
    expect(find.byKey(const Key('chat-online-unread')), findsOneWidget);
    expect(find.byKey(const Key('chat-online-read')), findsNothing);
    _expectDividerAligned(tester, 'Noura', TextDirection.ltr);
    expect(
      tester.widget<Text>(find.text('Noura')).style?.fontWeight,
      FontWeight.w700,
    );
    expect(
      tester.widget<Text>(find.text('Hadi')).style?.fontWeight,
      FontWeight.w500,
    );
    expect(chat.appActive, isTrue);
  });

  testWidgets('Arabic chat dividers stay aligned with the message', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(
      selfId: 'user-1',
      conversations: [
        ChatSummary(
          id: 'unread',
          title: 'Noura',
          updatedAt: DateTime.utc(2026, 2, 2),
          unreadCount: 3,
          peerId: 'user-2',
        ),
        ChatSummary(
          id: 'read',
          title: 'Hadi',
          updatedAt: DateTime.utc(2026, 2, 1),
          peerId: 'user-3',
        ),
      ],
    );

    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar'},
      authRepository: auth,
      chatRepository: chat,
      initialLocation: AppRoutes.chats,
    );

    expect(
      Directionality.of(tester.element(find.text('Noura'))),
      TextDirection.rtl,
    );
    _expectDividerAligned(tester, 'Noura', TextDirection.rtl);
    expect(find.byKey(const Key('chat-unread-unread')), findsOneWidget);
  });

  testWidgets('the sidebar and the Chats tab open the same screen', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);

    await pumpApp(tester, authRepository: auth);

    await tester.tap(find.text('Chats'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('chats-screen')), findsOneWidget);
    expect(find.byKey(const Key('chat-add')), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chats'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('chats-screen')), findsOneWidget);
    expect(find.byKey(const Key('chat-add')), findsOneWidget);
  });

  testWidgets('a new chat can be started from a name search', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(
      selfId: 'user-1',
      people: const [
        ChatPerson(id: 'user-1', name: 'Ada'),
        ChatPerson(id: 'user-2', name: 'Noura'),
      ],
    );

    await pumpApp(
      tester,
      authRepository: auth,
      chatRepository: chat,
      initialLocation: AppRoutes.chats,
    );

    await tester.tap(find.byKey(const Key('chat-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('chat-search')), 'Noura');
    await tester.tap(find.byKey(const Key('chat-search-submit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('chat-person-user-1')), findsNothing);
    await tester.tap(find.byKey(const Key('chat-person-user-2')));
    await tester.pumpAndSettle();

    expect(chat.startedDirect.single.userId, 'user-2');
    expect(find.byKey(const Key('chat-message')), findsOneWidget);
  });

  testWidgets('read receipts stay hidden until the message is read', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final sentAt = DateTime.utc(2026, 1, 2, 12);
    final chat = ScriptedChatRepository(
      selfId: 'user-1',
      conversations: [
        ChatSummary(
          id: 'c1',
          title: 'Noura',
          updatedAt: sentAt,
          peerId: 'user-2',
        ),
      ],
      messages: {
        'c1': [
          ChatMessage(
            id: 'm1',
            senderId: 'user-1',
            body: 'Hello',
            createdAt: sentAt,
            mine: true,
          ),
        ],
      },
      receipt: ChatReceipt(deliveredAt: sentAt.add(const Duration(minutes: 1))),
    );

    await pumpApp(
      tester,
      authRepository: auth,
      chatRepository: chat,
      initialLocation: AppRoutes.conversationPath('c1'),
    );

    expect(find.byKey(const Key('chat-receipt-delivered')), findsOneWidget);
    expect(find.byKey(const Key('chat-receipt-read')), findsNothing);
    expect(chat.readIds, contains('c1'));
    expect(find.text('Hello'), findsOneWidget);
  });

  test(
    'reading clears the shared count and a closed chat counts only incoming messages',
    () async {
      final chat = ScriptedChatRepository(
        selfId: 'user-1',
        conversations: [
          ChatSummary(
            id: 'c1',
            title: 'Noura',
            updatedAt: DateTime.utc(2026, 2, 2),
            unreadCount: 2,
            peerId: 'user-2',
          ),
        ],
      );
      final auth = AuthController(_session());
      addTearDown(auth.dispose);
      final inbox = ChatInbox(chat, auth);
      addTearDown(inbox.dispose);
      await inbox.refresh();

      expect(inbox.unreadTotal, 2);
      inbox.conversationOpened('c1');
      expect(inbox.unreadTotal, 0);
      expect(chat.readIds, contains('c1'));

      inbox.conversationClosed('c1');
      chat.inboxController.add(_message('incoming', mine: false));
      await _flushInbox();
      expect(inbox.unreadTotal, 1);

      chat.inboxController.add(_message('mine', mine: true));
      await _flushInbox();
      expect(inbox.unreadTotal, 1);

      inbox.conversationOpened('c1');
      chat.inboxController.add(_message('while-open', mine: false));
      await _flushInbox();
      expect(inbox.unreadTotal, 0);
      expect(chat.readIds, contains('c1'));
    },
  );

  test(
    'a closed conversation counts delivery without marking the message read',
    () async {
      final chat = ScriptedChatRepository(
        selfId: 'user-1',
        conversations: [
          ChatSummary(
            id: 'c1',
            title: 'Noura',
            updatedAt: DateTime.utc(2026, 2, 2),
            peerId: 'user-2',
          ),
        ],
      );
      final auth = AuthController(_session());
      addTearDown(auth.dispose);
      final inbox = ChatInbox(chat, auth);
      addTearDown(inbox.dispose);
      await inbox.refresh();

      chat.inboxController.add(_message('incoming', mine: false));
      await _flushInbox();

      expect(inbox.unreadTotal, 1);
      expect(chat.readIds, isEmpty);
      expect(chat.deliveredIds, contains('c1'));
    },
  );

  testWidgets('opening a conversation removes its unread badges immediately', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(
      selfId: 'user-1',
      conversations: [
        ChatSummary(
          id: 'unread',
          title: 'Noura',
          updatedAt: DateTime.utc(2026, 2, 2),
          unreadCount: 3,
          peerId: 'user-2',
        ),
      ],
    );

    await pumpApp(
      tester,
      authRepository: auth,
      chatRepository: chat,
      initialLocation: AppRoutes.chats,
    );

    expect(find.byKey(const Key('chat-unread-unread')), findsOneWidget);
    expect(find.byType(Badge), findsWidgets);

    await tester.tap(find.byKey(const Key('chat-unread')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('chat-unread-unread')), findsNothing);
    expect(find.byType(Badge), findsNothing);
    expect(chat.readIds, contains('unread'));

    await tester.tap(find.byKey(const Key('app-back')).last);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('chats-screen')), findsOneWidget);
    expect(find.byKey(const Key('chat-unread-unread')), findsNothing);
    expect(find.byType(Badge), findsNothing);
    expect(
      tester.widget<Text>(find.text('Noura')).style?.fontWeight,
      FontWeight.w500,
    );

    chat.inboxController.add(
      _message('after-close', mine: false, conversationId: 'unread'),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('chat-unread-unread')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('chat-unread-unread')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );

    chat.inboxController.add(
      _message('self', mine: true, conversationId: 'unread'),
    );
    await tester.pump();
    await tester.pump();

    expect(
      find.descendant(
        of: find.byKey(const Key('chat-unread-unread')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the sidebar chats badge uses the same unread total', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(
      selfId: 'user-1',
      conversations: [
        ChatSummary(
          id: 'unread',
          title: 'Noura',
          updatedAt: DateTime.utc(2026, 2, 2),
          unreadCount: 3,
          peerId: 'user-2',
        ),
      ],
    );

    await pumpApp(tester, authRepository: auth, chatRepository: chat);

    expect(find.byKey(const Key('nav-chats-unread')), findsOneWidget);

    await tester.tap(find.text('Chats'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-unread')));
    await tester.pumpAndSettle();

    expect(find.byType(Badge), findsNothing);

    await tester.tap(find.byKey(const Key('app-back')).last);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('nav-chats-unread')), findsNothing);
  });

  testWidgets('a live read receipt updates the open conversation in place', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final sentAt = DateTime.utc(2026, 1, 2, 12);
    final chat = ScriptedChatRepository(
      selfId: 'user-1',
      conversations: [
        ChatSummary(
          id: 'c1',
          title: 'Noura',
          updatedAt: sentAt,
          peerId: 'user-2',
        ),
      ],
      messages: {
        'c1': [
          ChatMessage(
            id: 'm1',
            senderId: 'user-1',
            body: 'Hello',
            createdAt: sentAt,
            mine: true,
          ),
        ],
      },
      receipt: ChatReceipt(deliveredAt: sentAt.add(const Duration(minutes: 1))),
    );

    await pumpApp(
      tester,
      authRepository: auth,
      chatRepository: chat,
      initialLocation: AppRoutes.conversationPath('c1'),
    );

    expect(find.byKey(const Key('chat-receipt-delivered')), findsOneWidget);

    final read = ChatReceipt(
      deliveredAt: sentAt.add(const Duration(minutes: 1)),
      readAt: sentAt.add(const Duration(minutes: 2)),
    );
    chat.receipt = read;
    chat.receiptControllers['c1']!.add(read);
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('chat-receipt-read')), findsOneWidget);
    expect(find.byKey(const Key('chat-receipt-delivered')), findsNothing);
    expect(find.text('Hello'), findsOneWidget);
  });

  testWidgets('deleting a conversation hides it only in this inbox', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(
      selfId: 'user-1',
      conversations: [
        ChatSummary(
          id: 'unread',
          title: 'Noura',
          updatedAt: DateTime.utc(2026, 2, 2),
          unreadCount: 3,
          peerId: 'user-2',
        ),
        ChatSummary(
          id: 'kept',
          title: 'Lina',
          updatedAt: DateTime.utc(2026, 2, 1),
          peerId: 'user-3',
        ),
      ],
    );

    await pumpApp(
      tester,
      authRepository: auth,
      chatRepository: chat,
      initialLocation: AppRoutes.chats,
    );

    await tester.longPress(find.byKey(const Key('chat-unread')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-delete-confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('chat-unread')), findsNothing);
    expect(find.text('Lina'), findsOneWidget);
    expect(chat.deletedIds, ['unread']);
    expect(find.byType(Badge), findsNothing);

    await tester.tap(find.byKey(const Key('chat-kept')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete conversation'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-delete-confirm')));
    await tester.pumpAndSettle();

    expect(chat.deletedIds, ['unread', 'kept']);
    expect(find.byKey(const Key('chat-kept')), findsNothing);
    expect(find.text('No conversations yet'), findsOneWidget);
  });

  testWidgets('a conversation opens on the latest message', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final start = DateTime.utc(2026, 4, 1, 9);
    final chat = ScriptedChatRepository(
      selfId: 'user-1',
      conversations: [
        ChatSummary(
          id: 'c1',
          title: 'Noura',
          updatedAt: start,
          peerId: 'user-2',
        ),
      ],
      messages: {
        'c1': [
          for (var index = 0; index < 12; index++)
            ChatMessage(
              id: 'm$index',
              senderId: index.isEven ? 'user-2' : 'user-1',
              body: index == 0 ? 'Oldest note' : 'Note $index',
              createdAt: start.add(Duration(minutes: index)),
              mine: index.isOdd,
            ),
          ChatMessage(
            id: 'latest',
            senderId: 'user-2',
            body: 'Latest note',
            createdAt: start.add(const Duration(hours: 2)),
            mine: false,
          ),
        ],
      },
    );

    await pumpApp(
      tester,
      authRepository: auth,
      chatRepository: chat,
      size: const Size(390, 700),
      initialLocation: AppRoutes.conversationPath('c1'),
    );

    expect(find.text('Latest note').hitTestable(), findsOneWidget);
    expect(find.text('Oldest note').hitTestable(), findsNothing);
    expect(
      tester.getTopLeft(find.text('Latest note')).dy,
      greaterThan(tester.getTopLeft(find.text('Note 11')).dy),
    );
  });

  testWidgets('swiping a chat reveals delete and asks before hiding it', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(
      selfId: 'user-1',
      conversations: [
        ChatSummary(
          id: 'unread',
          title: 'Noura',
          updatedAt: DateTime.utc(2026, 2, 2),
          unreadCount: 1,
          peerId: 'user-2',
        ),
        ChatSummary(
          id: 'kept',
          title: 'Lina',
          updatedAt: DateTime.utc(2026, 2, 1),
          peerId: 'user-3',
        ),
      ],
    );

    await pumpApp(
      tester,
      authRepository: auth,
      chatRepository: chat,
      initialLocation: AppRoutes.chats,
    );

    await tester.drag(
      find.byKey(const Key('chat-unread')),
      const Offset(-180, 0),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chat-swipe-delete-unread')), findsNothing);

    final before = tester.getTopLeft(find.byKey(const Key('chat-unread'))).dx;
    await tester.drag(
      find.byKey(const Key('chat-unread')),
      const Offset(180, 0),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chat-swipe-delete-unread')), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('chat-unread'))).dx,
      greaterThan(before + 40),
    );
    expect(
      tester.getCenter(find.byKey(const Key('chat-swipe-delete-unread'))).dx,
      lessThan(tester.getCenter(find.byKey(const Key('chat-unread'))).dx),
    );
    expect(chat.deletedIds, isEmpty);

    await tester.tap(find.byKey(const Key('chat-swipe-delete-unread')));
    await tester.pumpAndSettle();
    expect(find.text('Delete this conversation?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('chat-delete-confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('chat-unread')), findsNothing);
    expect(find.text('Lina'), findsOneWidget);
    expect(chat.deletedIds, ['unread']);
  });

  testWidgets('Arabic keeps the trash icon on the physical left', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(
      selfId: 'user-1',
      conversations: [
        ChatSummary(
          id: 'unread',
          title: 'Noura',
          updatedAt: DateTime.utc(2026, 2, 2),
          peerId: 'user-2',
        ),
      ],
    );
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar'},
      authRepository: auth,
      chatRepository: chat,
      initialLocation: AppRoutes.chats,
    );

    await tester.drag(
      find.byKey(const Key('chat-unread')),
      const Offset(-180, 0),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chat-swipe-delete-unread')), findsNothing);

    await tester.drag(
      find.byKey(const Key('chat-unread')),
      const Offset(180, 0),
    );
    await tester.pumpAndSettle();

    final icon = tester.getCenter(
      find.byKey(const Key('chat-swipe-delete-unread')),
    );
    final row = tester.getCenter(find.byKey(const Key('chat-unread')));
    expect(icon.dx, lessThan(row.dx));
    expect(
      Directionality.of(tester.element(find.byKey(const Key('chat-unread')))),
      TextDirection.rtl,
    );
  });
}

Future<void> _flushInbox() => Future<void>.delayed(Duration.zero);

void _expectDividerAligned(
  WidgetTester tester,
  String title,
  TextDirection direction,
) {
  final line = tester.getRect(find.byKey(const Key('chat-divider')).at(0));
  final text = tester.getRect(find.text(title));
  if (direction == TextDirection.ltr) {
    expect(line.left, closeTo(text.left, 1));
  } else {
    expect(line.right, closeTo(text.right, 1));
  }
  expect(line.height, lessThanOrEqualTo(1));
}

ChatMessage _message(
  String id, {
  required bool mine,
  String conversationId = 'c1',
}) {
  return ChatMessage(
    id: id,
    conversationId: conversationId,
    senderId: mine ? 'user-1' : 'user-2',
    body: id,
    createdAt: DateTime.utc(2026, 3, 1),
    mine: mine,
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
