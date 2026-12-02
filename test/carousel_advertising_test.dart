import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/account/domain/account_failure.dart';
import 'package:foursale_pro/features/account/domain/account_models.dart';
import 'package:foursale_pro/features/admin/data/admin_repository.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/auth/presentation/sign_in_screen.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_account_repository.dart';
import 'helpers/scripted_auth_repository.dart';

void main() {
  test('an advertising notification opens its inquiry', () {
    expect(
      AppRoutes.noticePath(
        entityType: 'advertising_inquiry',
        entityId: 'ticket-9',
      ),
      '/menu/carousel-advertising/ticket-9',
    );
    expect(AppRoutes.adminSection('advertising'), '/menu/admin/advertising');
    expect(
      AppRoutes.authReturnPath(
        Uri.parse(AppRoutes.signInReturn(AppRoutes.carouselAdvertising)),
      ),
      AppRoutes.carouselAdvertising,
    );
    expect(
      AppRoutes.authReturnPath(
        Uri.parse(
          AppRoutes.signInReturn(
            AppRoutes.carouselAdvertisingThreadPath('ticket-9'),
          ),
        ),
      ),
      '/menu/carousel-advertising/ticket-9',
    );
    expect(
      AppRoutes.authReturnPath(
        Uri.parse('/auth/sign-in?next=https://example.com'),
      ),
      isNull,
    );
    expect(
      AppRoutes.authReturnPath(Uri.parse('/auth/sign-in?next=/menu/support')),
      isNull,
    );
  });

  testWidgets('the heading stays readable when the carousel is empty', (
    tester,
  ) async {
    for (final theme in ['light', 'dark']) {
      await pumpApp(
        tester,
        size: const Size(320, 568),
        preferences: {'app.theme': theme},
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('advertising-slider')), findsNothing);
      expect(find.byKey(const Key('advertising-space')), findsNothing);
      expect(find.text('Want to advertise here?'), findsNothing);
      expect(find.byKey(const Key('home-headline')), findsOneWidget);

      await pumpApp(
        tester,
        size: const Size(320, 568),
        preferences: {'app.locale': 'ar', 'app.theme': theme},
      );
      expect(tester.takeException(), isNull);
      expect(find.text('تبي تعرض إعلانك اهني ؟'), findsNothing);
      expect(find.byKey(const Key('home-advertising-contact')), findsNothing);
      expect(find.byKey(const Key('home-headline')), findsOneWidget);
    }
  });

  testWidgets('home and the side menu open the same advertising screen', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(390, 844));

    expect(find.byKey(const Key('home-advertising-contact')), findsNothing);
    await tester.tap(find.byKey(const Key('home-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-contact-administration')));
    await tester.pumpAndSettle();

    expect(find.text('Contact Administration'), findsOneWidget);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SignInScreen>(find.byType(SignInScreen)).returnPath,
      AppRoutes.administration,
    );
  });

  testWidgets('a failed inquiry stays in the form and retries once', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      sendFailure: const AccountFailure(AccountFailureKind.network),
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.carouselAdvertising,
    );

    await tester.enterText(
      find.byKey(const Key('advertising-subject')),
      'Shop banner',
    );
    await tester.enterText(
      find.byKey(const Key('advertising-message')),
      'Please feature my shop.',
    );
    await tester.tap(find.byKey(const Key('advertising-send')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not reach ALSOOR'), findsOneWidget);
    expect(find.text('Shop banner'), findsOneWidget);
    expect(find.text('Please feature my shop.'), findsOneWidget);
    expect(account.opened, isEmpty);
    expect(find.text('Carousel Advertising'), findsOneWidget);

    account.sendFailure = null;
    await tester.tap(find.byKey(const Key('advertising-retry')));
    await tester.pumpAndSettle();

    expect(account.opened, hasLength(1));
    expect(account.opened.single.category, 'advertising');
    expect(account.opened.single.clientKey, isNotNull);
    expect(find.text('Please feature my shop.'), findsOneWidget);
    final again = await account.openSupportTicket(
      subject: 'Shop banner',
      body: 'Please feature my shop.',
      category: 'advertising',
      clientKey: account.opened.single.clientKey,
    );
    expect(again, account.opened.single.id);
    expect(account.opened, hasLength(1));
  });

  testWidgets('a failed reply is not duplicated', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      sendFailure: const AccountFailure(AccountFailureKind.network),
      thread: SupportThread(
        subject: 'Carousel advertising',
        status: 'open',
        category: 'advertising',
        messages: [
          SupportChatMessage(
            id: 'm1',
            body: 'Please feature my shop.',
            isStaff: false,
            authorId: 'user-1',
            createdAt: DateTime.utc(2026, 11, 9),
          ),
        ],
      ),
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.carouselAdvertisingThreadPath('ticket-9'),
    );

    await tester.enterText(
      find.byKey(const Key('support-reply')),
      'Monday works.',
    );
    await tester.tap(find.byKey(const Key('support-reply-send')));
    await tester.pumpAndSettle();

    expect(find.text('Monday works.'), findsOneWidget);
    expect(account.sent, isEmpty);

    account.sendFailure = null;
    await tester.tap(find.byKey(const Key('support-reply-retry')));
    await tester.pumpAndSettle();

    expect(account.sent, hasLength(1));
    expect(account.sent.single.clientKey, isNotNull);
    await account.sendSupportMessage(
      ticketId: 'ticket-9',
      body: 'Monday works.',
      clientKey: account.sent.single.clientKey,
    );
    expect(account.sent, hasLength(1));
    expect(find.text('Monday works.'), findsOneWidget);
  });

  testWidgets('technical support does not list advertising inquiries', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      tickets: [
        SupportTicketSummary(
          id: 'ticket-1',
          subject: 'Photo upload',
          status: 'open',
          category: 'technical',
          updatedAt: DateTime.utc(2026, 11, 9),
        ),
        SupportTicketSummary(
          id: 'ticket-2',
          subject: 'Feature my shop',
          status: 'open',
          category: 'advertising',
          updatedAt: DateTime.utc(2026, 11, 9),
        ),
      ],
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.support,
    );

    expect(find.text('Photo upload'), findsOneWidget);
    expect(find.text('Feature my shop'), findsNothing);
  });

  testWidgets('the open admin inbox shows a new inquiry without refresh', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final tickets = <SupportTicketSummary>[];
    final account = ScriptedAccountRepository(tickets: tickets, isAdmin: true);

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      adminRepository: const _AllowAdmin(),
      initialLocation: AppRoutes.adminSection('advertising'),
    );

    expect(find.text('Advertising Inquiries'), findsOneWidget);
    expect(find.text('No advertising inquiries'), findsOneWidget);

    tickets.add(
      SupportTicketSummary(
        id: 'ad-1',
        subject: 'Feature my shop',
        status: 'open',
        category: 'advertising',
        updatedAt: DateTime.utc(2026, 11, 9),
      ),
    );
    account.deskEvents.add(null);
    await tester.pumpAndSettle();

    expect(find.text('Feature my shop'), findsOneWidget);
    expect(find.text('No advertising inquiries'), findsNothing);

    tickets
      ..clear()
      ..add(
        SupportTicketSummary(
          id: 'ad-1',
          subject: 'Feature my shop',
          status: 'pending_user',
          category: 'advertising',
          updatedAt: DateTime.utc(2026, 11, 9, 1),
        ),
      );
    account.deskEvents.add(null);
    await tester.pumpAndSettle();

    expect(find.text('Feature my shop'), findsOneWidget);
    expect(find.text('Waiting for you'), findsOneWidget);
  });

  testWidgets('an open conversation shows the admin reply when it arrives', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final messages = <SupportChatMessage>[
      SupportChatMessage(
        id: 'm1',
        body: 'Please feature my shop.',
        isStaff: false,
        authorId: 'user-1',
        createdAt: DateTime.utc(2026, 11, 9),
      ),
    ];
    final account = ScriptedAccountRepository(
      thread: SupportThread(
        subject: 'Carousel advertising',
        status: 'open',
        category: 'advertising',
        messages: messages,
      ),
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.carouselAdvertisingThreadPath('ticket-9'),
    );
    expect(find.text('Please feature my shop.'), findsOneWidget);
    expect(find.text('Send the artwork.'), findsNothing);

    messages.add(
      SupportChatMessage(
        id: 'm2',
        body: 'Send the artwork.',
        isStaff: true,
        authorId: 'admin-1',
        createdAt: DateTime.utc(2026, 11, 9, 1),
      ),
    );
    account.threadEvents.add(null);
    await tester.pumpAndSettle();

    expect(find.text('Send the artwork.'), findsOneWidget);
    expect(find.text('ALSOOR support'), findsOneWidget);
  });

  testWidgets('another account cannot open the inquiry', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      threadFailure: const AccountFailure(AccountFailureKind.notFound),
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.carouselAdvertisingThreadPath('ticket-9'),
    );

    expect(find.text('This could not be found.'), findsOneWidget);
    expect(find.text('Please feature my shop.'), findsNothing);
  });

  testWidgets('a closed inquiry can be reopened', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      thread: const SupportThread(
        subject: 'Carousel advertising',
        status: 'closed',
        category: 'advertising',
        messages: [],
      ),
    );

    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.carouselAdvertisingThreadPath('ticket-9'),
    );

    expect(find.byKey(const Key('support-reply')), findsNothing);
    await tester.tap(find.byKey(const Key('advertising-reopen')));
    await tester.pumpAndSettle();

    expect(account.ticketStatuses['ticket-9'], 'open');
    expect(find.byKey(const Key('support-reply')), findsOneWidget);
  });

  testWidgets('verification opens an account ticket and waits for send', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository();
    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.accountVerification,
    );

    expect(find.text('Account verification'), findsWidgets);
    expect(find.text('I would like to verify my account'), findsOneWidget);
    expect(account.opened, isEmpty);
    expect(find.byKey(const Key('verification-send')), findsOneWidget);

    await tester.tap(find.byKey(const Key('verification-send')));
    await tester.pumpAndSettle();

    expect(account.opened, hasLength(1));
    expect(account.opened.single.category, 'account');
    expect(account.opened.single.subject, 'I would like to verify my account');
    expect(account.opened.single.body, 'I would like to verify my account');
    expect(
      find.text('Your verification request was sent to administration.'),
      findsOneWidget,
    );
  });

  testWidgets('Arabic verification keeps its subject until send', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository();
    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      preferences: const {'app.locale': 'ar'},
      initialLocation: AppRoutes.accountVerification,
    );

    expect(find.text('أرغب في توثيق حسابي'), findsOneWidget);
    expect(find.text('إعلان في السلايدر'), findsNothing);
    expect(account.opened, isEmpty);
  });

  testWidgets('a failed verification request keeps the extra message', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final account = ScriptedAccountRepository(
      sendFailure: const AccountFailure(AccountFailureKind.network),
    );
    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.accountVerification,
    );
    await tester.enterText(
      find.byKey(const Key('verification-message')),
      'My shop is registered.',
    );
    await tester.tap(find.byKey(const Key('verification-send')));
    await tester.pumpAndSettle();

    expect(account.opened, isEmpty);
    expect(find.text('My shop is registered.'), findsOneWidget);
    expect(find.text('I would like to verify my account'), findsOneWidget);

    account.sendFailure = null;
    await tester.tap(find.byKey(const Key('verification-retry')));
    await tester.pumpAndSettle();
    expect(account.opened, hasLength(1));
    expect(account.opened.single.category, 'account');
    expect(account.opened.single.body, 'My shop is registered.');
    final again = await account.openSupportTicket(
      subject: account.opened.single.subject,
      body: account.opened.single.body,
      category: 'account',
      clientKey: account.opened.single.clientKey,
    );
    expect(again, account.opened.single.id);
    expect(account.opened, hasLength(1));
  });

  testWidgets('a verified account is not offered another request', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada Lovelace',
        username: 'ada',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
        isVerified: true,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: ScriptedAccountRepository(),
      initialLocation: AppRoutes.accountVerification,
    );
    expect(find.byKey(const Key('verification-already')), findsOneWidget);
    expect(find.byKey(const Key('verification-send')), findsNothing);
    expect(find.byKey(const Key('blue-verified-badge')), findsNothing);
  });

  testWidgets('profile offers verification only to an unverified account', (
    tester,
  ) async {
    for (final theme in ['light', 'dark']) {
      for (final locale in ['en', 'ar']) {
        final auth = _session();
        addTearDown(auth.dispose);
        await pumpApp(
          tester,
          authRepository: auth,
          preferences: {'app.theme': theme, 'app.locale': locale},
          initialLocation: AppRoutes.profile,
        );
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('request-verification')), findsNothing);
        expect(
          find.text(locale == 'ar' ? 'وثّق حسابك' : 'Verify Your Account'),
          findsNothing,
        );
        expect(find.text(locale == 'ar' ? 'أفراد' : 'Individuals'), findsNothing);
      }
    }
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

class _AllowAdmin extends UnavailableAdminRepository {
  const _AllowAdmin();

  @override
  Future<bool> currentUserIsAdmin() async => true;

  @override
  Future<bool?> adminRole() async => true;
}
