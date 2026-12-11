import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/theme/app_colors.dart';
import 'package:foursale_pro/features/account/domain/account_failure.dart';
import 'package:foursale_pro/features/account/domain/account_models.dart';
import 'package:foursale_pro/features/account/domain/notification_preferences.dart';
import 'package:foursale_pro/features/account/presentation/support_screens.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_account_repository.dart';
import 'helpers/scripted_auth_repository.dart';

void main() {
  testWidgets(
    'the home menu opens about, and the web address is not invented',
    (tester) async {
      await pumpApp(tester);

      await tester.tap(find.byKey(const Key('home-menu')));
      await tester.pumpAndSettle();

      expect(find.text('About us'), findsOneWidget);
      expect(find.text('About the developer'), findsNothing);
      expect(find.byKey(const Key('menu-developer')), findsNothing);
      expect(
        tester.getTopLeft(find.byKey(const Key('menu-find-it'))).dy,
        greaterThan(tester.getTopLeft(find.byKey(const Key('menu-about'))).dy),
      );
      expect(find.text('Favorites'), findsNothing);
      expect(find.text('My ads'), findsNothing);
      expect(find.byKey(const Key('menu-chats')), findsNothing);
      expect(find.text('Notifications'), findsNothing);
      expect(find.text('Settings'), findsNothing);
      expect(
        tester
            .widget<Text>(
              find.descendant(
                of: find.byKey(const Key('menu-about')),
                matching: find.text('About us'),
              ),
            )
            .textAlign,
        TextAlign.start,
      );
      expect(
        tester
            .getCenter(
              find.descendant(
                of: find.byKey(const Key('menu-about')),
                matching: find.byType(Image),
              ),
            )
            .dx,
        lessThan(tester.getCenter(find.text('About us')).dx),
      );
      expect(
        tester.getTopLeft(find.byKey(const Key('menu-privacy'))).dy,
        greaterThan(tester.getTopLeft(find.byKey(const Key('menu-about'))).dy),
      );
      expect(find.text('Web QR code'), findsOneWidget);
      expect(find.text('Technical support'), findsOneWidget);
      expect(find.text('Terms and conditions'), findsOneWidget);
      expect(find.text('Privacy policy'), findsOneWidget);
      expect(find.byKey(const Key('menu-sign-out')), findsNothing);
      expect(find.byKey(const Key('menu-delete-account')), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Sign in'), findsNothing);

      await tester.tap(find.byKey(const Key('menu-about')));
      await tester.pumpAndSettle();
      expect(find.textContaining('classifieds marketplace'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('menu-web-qr')));
      await tester.pumpAndSettle();
      expect(find.text('https://alsoor.shop'), findsOneWidget);
      expect(find.byKey(const Key('website-qr')), findsOneWidget);
    },
  );

  testWidgets('Arabic menu keeps the start edge and right-to-left text', (
    tester,
  ) async {
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar'},
      initialLocation: AppRoutes.menu,
    );

    expect(find.text('من نحن'), findsOneWidget);
    expect(find.text('عن المطوّر'), findsNothing);
    expect(find.byKey(const Key('menu-developer')), findsNothing);
    expect(
      tester.getTopLeft(find.byKey(const Key('menu-find-it'))).dy,
      greaterThan(tester.getTopLeft(find.byKey(const Key('menu-about'))).dy),
    );
    expect(find.widgetWithText(FilledButton, 'تسجيل الدخول'), findsNothing);
    expect(
      Directionality.of(tester.element(find.byKey(const Key('menu-about')))),
      TextDirection.rtl,
    );
    expect(
      tester
          .widget<Text>(
            find.descendant(
              of: find.byKey(const Key('menu-about')),
              matching: find.text('من نحن'),
            ),
          )
          .textAlign,
      TextAlign.start,
    );
    expect(
      tester
          .getCenter(
            find.descendant(
              of: find.byKey(const Key('menu-about')),
              matching: find.byType(Image),
            ),
          )
          .dx,
      greaterThan(tester.getCenter(find.text('من نحن')).dx),
    );
  });

  testWidgets('a guest is asked to sign in before favorites', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Account Settings'), findsNothing);
    expect(find.text('Recently viewed'), findsOneWidget);
    await tester.tap(find.text('Preferences'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-row-favorites')), findsNothing);
    expect(find.text('Language'), findsOneWidget);
  });

  testWidgets('favorites show saved rows and refuse a missing configuration', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      favorites: [
        FavoriteItem(
          id: 'fav-1',
          listingId: 'listing-1',
          title: 'Blue Camry',
          priceKwd: 2500,
          status: 'active',
          expiresAt: DateTime.now().add(const Duration(days: 10)),
          unavailable: false,
        ),
      ],
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.favorites,
    );

    expect(find.text('Blue Camry'), findsOneWidget);
    expect(find.text('No favorites yet'), findsNothing);
  });

  testWidgets('an unconfigured account does not pretend favorites are empty', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);

    await pumpApp(
      tester,
      authRepository: auth,
      initialLocation: AppRoutes.favorites,
    );

    expect(find.textContaining('Supabase is not configured'), findsOneWidget);
    expect(find.text('No favorites yet'), findsNothing);
  });

  testWidgets('notification groups save and the master switch updates them', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(notificationsOn: true);

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.notificationSettings,
    );

    expect(find.textContaining('no category setting to save'), findsNothing);
    expect(find.byKey(const Key('notify-messages')), findsOneWidget);
    expect(find.byKey(const Key('notify-support')), findsOneWidget);
    final switches = tester.widgetList<Switch>(find.byType(Switch)).toList();
    expect(switches.where((item) => item.onChanged == null), isEmpty);
    expect(switches, hasLength(kNotificationGroups.length + 1));
    final switchTheme = Theme.of(
      tester.element(find.byType(Switch).first),
    ).switchTheme;
    expect(switchTheme.trackColor!.resolve({}), AppColors.controlInactive);
    expect(
      switchTheme.trackColor!.resolve({WidgetState.selected}),
      AppColors.controlActive,
    );
    expect(switchTheme.thumbColor!.resolve({}), Colors.white);
    expect(
      switchTheme.thumbColor!.resolve({WidgetState.selected}),
      Colors.white,
    );

    await tester.tap(find.byKey(const Key('notify-messages')));
    await tester.pump();

    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('notify-messages')))
          .value,
      isFalse,
    );
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('notify-support')))
          .value,
      isTrue,
    );
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('notification-master')))
          .value,
      isTrue,
    );

    await tester.pumpAndSettle();

    expect(account.typeChanges.single.types, {'chat_message'});
    expect(account.typeChanges.single.enabled, isFalse);
    expect(account.preferences['chat_message']?.inApp, isFalse);
    expect(account.preferences.containsKey('support_reply'), isFalse);
    expect(account.lastEnabled, isNull);

    await tester.tap(find.byKey(const Key('notify-support')));
    await tester.pumpAndSettle();

    expect(account.typeChanges, hasLength(2));
    expect(account.typeChanges.last.types, {'support_reply'});
    expect(account.typeChanges.last.enabled, isFalse);
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('notify-messages')))
          .value,
      isFalse,
    );
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('notify-support')))
          .value,
      isFalse,
    );
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('notification-master')))
          .value,
      isTrue,
    );
    expect(account.lastEnabled, isNull);

    await tester.tap(find.byKey(const Key('notification-master')));
    await tester.pumpAndSettle();

    expect(account.lastEnabled, isFalse);
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('notification-master')))
          .value,
      isFalse,
    );
  });

  testWidgets('a failed support message stays in the form', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      sendFailure: const AccountFailure(AccountFailureKind.network),
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.support,
    );

    await tester.tap(find.byKey(const Key('support-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مشكلة تسجيل الدخول أو إنشاء الحساب.').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('support-message')),
      'The button does nothing.',
    );
    await tester.tap(find.byKey(const Key('support-send')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not reach ALSOOR'), findsOneWidget);
    expect(find.text('مشكلة تسجيل الدخول أو إنشاء الحساب.'), findsWidgets);
    expect(account.opened, isEmpty);
  });

  testWidgets('a support ticket opens a thread with the admin reply', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository();

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.support,
    );

    await tester.tap(find.byKey(const Key('support-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مشكلة تسجيل الدخول أو إنشاء الحساب.').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('support-message')),
      'The button does nothing.',
    );
    await tester.tap(find.byKey(const Key('support-send')));
    await tester.pumpAndSettle();

    expect(account.opened, hasLength(1));
    expect(find.text('The button does nothing.'), findsOneWidget);
    expect(find.text('We are looking into it.'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('ALSOOR support'), findsOneWidget);
    expect(find.byKey(const Key('support-admin-status')), findsNothing);
    expect(
      find.text('New messages appear here as they arrive.'),
      findsOneWidget,
    );
  });

  testWidgets('an unread support ticket stays visible in the history', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      tickets: [
        SupportTicketSummary(
          id: 'ticket-9',
          subject: 'Photo upload',
          status: 'open',
          updatedAt: DateTime.utc(2026, 3, 1),
          requesterName: 'Noura',
          unread: true,
        ),
      ],
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.support,
    );

    expect(find.byKey(const Key('support-unread-ticket-9')), findsOneWidget);
    expect(find.textContaining('Noura'), findsOneWidget);
    expect(find.text('Photo upload'), findsOneWidget);
    expect(find.textContaining('Other'), findsOneWidget);
    expect(find.byKey(const Key('support-search')), findsNothing);
    expect(find.widgetWithText(FilterChip, 'Open'), findsNothing);
  });

  testWidgets('an administrator can close a support ticket', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(isAdmin: true);

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.supportThreadPath('ticket-1'),
    );

    await tester.tap(find.byKey(const Key('support-admin-status')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Closed'));
    await tester.pumpAndSettle();

    expect(account.supportStatusChanges.single.ticketId, 'ticket-1');
    expect(account.supportStatusChanges.single.status, 'closed');

    await tester.tap(find.byKey(const Key('support-admin-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Technical').last);
    await tester.pumpAndSettle();

    expect(account.supportCategoryChanges.single.ticketId, 'ticket-1');
    expect(account.supportCategoryChanges.single.category, 'technical');
  });

  testWidgets('the requester sees each saved ticket status', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      isAdmin: true,
      tickets: [
        SupportTicketSummary(
          id: 'ticket-1',
          subject: 'Hello',
          status: 'open',
          updatedAt: DateTime.utc(2026, 3, 1),
        ),
      ],
      thread: const SupportThread(
        subject: 'Hello',
        status: 'open',
        messages: [],
      ),
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.support,
    );
    await tester.tap(find.text('Hello'));
    await tester.pumpAndSettle();

    Future<void> expectStatus(String label, String status) async {
      await tester.pumpAndSettle();
      expect(find.text(label), findsWidgets);
      expect(
        _badgeColor(tester, const Key('support-status-badge')),
        supportStatusColor(status),
      );
    }

    await expectStatus('Open', 'open');
    for (final step in const [
      ('In Progress', 'in_progress'),
      ('Resolved', 'resolved'),
      ('Closed', 'closed'),
    ]) {
      await tester.tap(find.byKey(const Key('support-admin-status')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(PopupMenuItem<String>, step.$1));
      await expectStatus(step.$1, step.$2);
    }

    await tester.tap(find.byKey(const Key('app-back')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('support-status-ticket-1')),
        matching: find.text('Closed'),
      ),
      findsOneWidget,
    );
    expect(
      _badgeColor(tester, const Key('support-status-ticket-1')),
      supportStatusColor('closed'),
    );
  });

  testWidgets('a failed status change keeps the last saved status', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      isAdmin: true,
      thread: const SupportThread(
        subject: 'Hello',
        status: 'open',
        messages: [],
      ),
    )..statusUpdateFailure = const AccountFailure(AccountFailureKind.unknown);

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.supportThreadPath('ticket-1'),
    );
    await tester.tap(find.byKey(const Key('support-admin-status')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Closed').last);
    await tester.pumpAndSettle();

    expect(find.text('Something went wrong. Try again.'), findsWidgets);
    expect(find.text('Open'), findsWidgets);
    expect(account.ticketStatuses, isEmpty);
    expect(
      _badgeColor(tester, const Key('support-status-badge')),
      supportStatusColor('open'),
    );
  });

  testWidgets('another account sees the badge and cannot change status', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      tickets: [
        SupportTicketSummary(
          id: 'ticket-4',
          subject: 'Billing',
          status: 'in_progress',
          updatedAt: DateTime.utc(2026, 4, 1),
        ),
      ],
      thread: const SupportThread(
        subject: 'Billing',
        status: 'in_progress',
        messages: [],
      ),
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.support,
    );
    expect(find.text('In Progress'), findsOneWidget);
    expect(find.byKey(const Key('support-admin-status')), findsNothing);

    await tester.tap(find.text('Billing'));
    await tester.pumpAndSettle();
    expect(find.text('In Progress'), findsWidgets);
    expect(find.byKey(const Key('support-admin-status')), findsNothing);
    expect(
      _badgeColor(tester, const Key('support-status-badge')),
      supportStatusColor('in_progress'),
    );
  });

  testWidgets('an administrator keeps the support status filters', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(isAdmin: true);

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.support,
    );

    expect(find.byKey(const Key('support-search')), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Open'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Closed'), findsOneWidget);
  });
}

Color _badgeColor(WidgetTester tester, Key key) {
  final box = tester.widget<DecoratedBox>(
    find.descendant(of: find.byKey(key), matching: find.byType(DecoratedBox)),
  );
  return (box.decoration as BoxDecoration).color!;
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
