import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/account/domain/account_models.dart';
import 'package:foursale_pro/features/account/domain/notification_preferences.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/chats/domain/chat_models.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_account_repository.dart';
import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_chat_repository.dart';

void main() {
  test('every notification type belongs to one group', () {
    final seen = <String>{};
    for (final group in kNotificationGroups) {
      for (final type in group.types) {
        expect(kNotificationTypes, contains(type));
        expect(seen.add(type), isTrue, reason: type);
      }
    }
    expect(seen, kNotificationTypes.toSet());
  });

  testWidgets('followers show a count and follow back', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      followers: [
        const FollowEntry(
          id: 'row-1',
          name: 'Noura',
          alternateName: null,
          isCompany: false,
          unavailable: false,
          subjectId: 'user-2',
          followerCount: 4,
        ),
        const FollowEntry(
          id: 'row-self',
          name: 'Ada Lovelace',
          alternateName: null,
          isCompany: false,
          unavailable: false,
          subjectId: 'user-1',
          followerCount: 1,
        ),
      ],
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.follows,
    );

    expect(find.text('Noura'), findsOneWidget);
    expect(find.text('4 followers'), findsOneWidget);
    expect(find.byKey(const Key('follow-user-1')), findsNothing);
    await tester.tap(find.byKey(const Key('follow-user-2')));
    await tester.pumpAndSettle();

    expect(account.followChanges.single.userId, 'user-2');
    expect(account.followChanges.single.following, isTrue);
  });

  testWidgets('a chat notification opens that conversation', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      notifications: [
        InboxNotice(
          id: 'notice-1',
          type: 'chat_message',
          titleEn: 'New message',
          titleAr: 'رسالة جديدة',
          bodyEn: 'Hello',
          bodyAr: 'مرحبا',
          entityType: 'conversation',
          entityId: 'direct-user-2',
          createdAt: DateTime.utc(2026, 1, 2),
          read: false,
        ),
      ],
    );
    final chat = ScriptedChatRepository(
      conversations: [
        ChatSummary(
          id: 'direct-user-2',
          title: 'Noura',
          updatedAt: DateTime.utc(2026, 1, 2),
        ),
      ],
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      chatRepository: chat,
      initialLocation: AppRoutes.home,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account Settings'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsWidgets);
    await tester.tap(find.byKey(const Key('profile-row-notifications')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New message'));
    await tester.pumpAndSettle();

    expect(find.text('Noura'), findsOneWidget);
    expect(find.byKey(const Key('chat-message')), findsOneWidget);
    expect(account.notifications.single.read, isTrue);
  });

  testWidgets('deleted notifications do not come back', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      notifications: [
        InboxNotice(
          id: 'notice-1',
          type: 'chat_message',
          titleEn: 'New message',
          titleAr: 'رسالة جديدة',
          bodyEn: 'Hello',
          bodyAr: 'مرحبا',
          entityType: 'conversation',
          entityId: 'direct-user-2',
          createdAt: DateTime.utc(2026, 1, 2),
          read: false,
        ),
        InboxNotice(
          id: 'notice-2',
          type: 'system',
          titleEn: 'Listing update',
          titleAr: 'تحديث إعلان',
          bodyEn: 'Price changed',
          bodyAr: 'تغير السعر',
          entityType: 'listing',
          entityId: 'listing-1',
          createdAt: DateTime.utc(2026, 1, 1),
          read: true,
        ),
      ],
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.notifications,
    );
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const Key('notice-tile-notice-1')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('New message'), findsNothing);
    expect(account.notifications.map((item) => item.id), ['notice-2']);

    await tester.tap(find.byKey(const Key('notice-delete-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('notice-delete-all-confirm')));
    await tester.pumpAndSettle();

    expect(account.notifications, isEmpty);
    expect(find.text('No notifications'), findsOneWidget);

    await tester.tap(find.byKey(const Key('app-back')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-row-notifications')));
    await tester.pumpAndSettle();
    expect(find.text('Listing update'), findsNothing);
    expect(find.text('No notifications'), findsOneWidget);
  });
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
