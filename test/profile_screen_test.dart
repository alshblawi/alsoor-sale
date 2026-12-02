import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/admin/administrator_directory.dart';
import 'package:foursale_pro/features/account/domain/account_models.dart';
import 'package:foursale_pro/features/admin/data/admin_repository.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_account_repository.dart';
import 'helpers/scripted_auth_repository.dart';

Finder navItem(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('profile stats use stored counts and hide an empty rating', (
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
        bio: 'Notes',
        followerCount: 7,
        ratingAverage: 0,
        ratingCount: 0,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      accountRepository: ScriptedAccountRepository(listingCount: 3),
    );

    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Verify Your Account'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('Likes'), findsOneWidget);
    expect(find.text('No ratings yet'), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(const Key('profile-received-likes'))).data,
      '0',
    );
    expect(find.text('0.0'), findsNothing);
    expect(find.text('Language'), findsNothing);
    expect(find.text('Appearance'), findsNothing);
    expect(find.text('About ALSOOR'), findsNothing);
    expect(find.byKey(const Key('profile-row-listings')), findsNothing);
    expect(find.byKey(const Key('sign-out-button')), findsOneWidget);
    expect(find.text('Delete account'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('profile-row-settings'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('sign-out-button'))).dy),
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('sign-out-button'))).dy,
      lessThan(
        tester.getTopLeft(find.byKey(const Key('menu-delete-account'))).dy,
      ),
    );
    expect(
      find.ancestor(
        of: find.byKey(const Key('sign-out-button')),
        matching: find.byType(SingleChildScrollView),
      ),
      findsOneWidget,
    );
    expect(
      find.ancestor(
        of: find.byKey(const Key('menu-delete-account')),
        matching: find.byType(SingleChildScrollView),
      ),
      findsOneWidget,
    );
    final signOut = tester.widget<OutlinedButton>(
      find.byKey(const Key('sign-out-button')),
    );
    expect(signOut.style?.foregroundColor?.resolve({}), isNotNull);
    final delete = tester.widget<OutlinedButton>(
      find.byKey(const Key('menu-delete-account')),
    );
    expect(delete.style?.side?.resolve({}), signOut.style?.side?.resolve({}));
  });

  testWidgets('Arabic account actions keep sign out above delete', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada Lovelace',
        username: 'ada',
        preferredLanguage: 'ar',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      preferences: const {'app.locale': 'ar'},
    );

    await tester.tap(navItem('حسابي'));
    await tester.pumpAndSettle();

    expect(find.text('حذف الحساب'), findsOneWidget);
    expect(find.text('تسجيل الخروج'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('profile-row-settings'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('sign-out-button'))).dy),
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('sign-out-button'))).dy,
      lessThan(
        tester.getTopLeft(find.byKey(const Key('menu-delete-account'))).dy,
      ),
    );
    expect(
      find.ancestor(
        of: find.byKey(const Key('menu-delete-account')),
        matching: find.byType(SingleChildScrollView),
      ),
      findsOneWidget,
    );
  });

  testWidgets('account actions scroll with the profile and clear the nav', (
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
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(tester, authRepository: auth, size: const Size(390, 700));

    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();

    final before = tester.getTopLeft(find.byKey(const Key('sign-out-button')));
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -240),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const Key('sign-out-button'))).dy,
      lessThan(before.dy),
    );

    final position = tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          ),
        )
        .position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pump();

    final nav = tester.getRect(find.byType(NavigationBar));
    final delete = tester.getRect(find.byKey(const Key('menu-delete-account')));
    expect(delete.bottom, lessThanOrEqualTo(nav.top));
    expect(nav.top - delete.bottom, inInclusiveRange(16, 24));
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unconfirmed email does not show the verified mark', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(
      emailConfirmed: false,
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
    await pumpApp(tester, authRepository: auth);

    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('profile-email-verified')), findsNothing);
    expect(find.text('Verified'), findsNothing);
    expect(find.text('Resend email'), findsOneWidget);
  });

  testWidgets('a real rating is shown and edit profile writes name and bio', (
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
        followerCount: 1,
        ratingAverage: 4.5,
        ratingCount: 2,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(tester, authRepository: auth);

    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Likes'), findsOneWidget);
    expect(find.text('4.5'), findsNothing);
    expect(find.text('No ratings yet'), findsNothing);

    await tester.tap(find.byKey(const Key('profile-edit')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('edit-profile-name')),
      'Ada Byron',
    );
    await tester.enterText(
      find.byKey(const Key('edit-profile-bio')),
      'Mathematician',
    );
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Edit Profile'), findsWidgets);
    await tester.tap(find.byKey(const Key('edit-profile-save')));
    await tester.pumpAndSettle();

    expect(auth.lastProfileUpdate?.displayName, 'Ada Byron');
    expect(auth.lastProfileUpdate?.bio, 'Mathematician');
    expect(auth.lastProfileUpdate?.avatar, isFalse);
    expect(find.text('Profile updated.'), findsOneWidget);
  });

  testWidgets('edit profile stays centered in Arabic and English', (
    tester,
  ) async {
    Future<void> check(Size size, String locale, String label) async {
      final auth = RestoredSessionRepository(
        profile: UserProfile(
          id: 'user-1',
          displayName: 'Ada Lovelace',
          username: 'ada',
          preferredLanguage: locale,
          status: 'active',
          suspendedUntil: null,
        ),
      );
      addTearDown(auth.dispose);
      await pumpApp(
        tester,
        size: size,
        authRepository: auth,
        preferences: {'app.locale': locale},
      );
      await tester.tap(navItem(label));
      await tester.pumpAndSettle();
      final button = tester.getRect(find.byKey(const Key('profile-edit')));
      final screen = tester.getSize(find.byType(Scaffold).first);
      expect((button.center.dx - screen.width / 2).abs(), lessThan(1));
    }

    await check(const Size(375, 2400), 'en', 'Profile');
    await check(const Size(430, 2400), 'ar', 'حسابي');
  });

  testWidgets(
    'removing a profile picture asks first and clears only the avatar',
    (tester) async {
      final auth = RestoredSessionRepository(
        profile: const UserProfile(
          id: 'user-1',
          displayName: 'Ada Lovelace',
          username: 'ada',
          preferredLanguage: 'en',
          status: 'active',
          suspendedUntil: null,
          bio: 'Notes',
          avatarPath: 'user-1/photo.jpg',
          avatarUrl: 'https://example.test/photo.jpg',
        ),
      );
      addTearDown(auth.dispose);
      await pumpApp(tester, authRepository: auth);
      await tester.tap(navItem('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-edit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('remove-profile-photo')), findsOneWidget);

      await tester.tap(find.byKey(const Key('remove-profile-photo')));
      await tester.pumpAndSettle();
      expect(find.text('Remove profile picture'), findsWidgets);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(auth.lastProfileUpdate, isNull);
      expect(find.byKey(const Key('remove-profile-photo')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('edit-profile-name')),
        'Changed Name',
      );
      await tester.tap(find.byKey(const Key('remove-profile-photo')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Remove profile picture'),
      );
      await tester.pumpAndSettle();

      expect(auth.lastProfileUpdate?.clearAvatar, isTrue);
      expect(auth.lastProfileUpdate?.displayName, 'Ada Lovelace');
      expect(auth.lastProfileUpdate?.bio, 'Notes');
      expect(auth.currentProfile.avatarPath, isNull);
      expect(find.byKey(const Key('remove-profile-photo')), findsNothing);
    },
  );

  testWidgets('saved searches lists stored rows and an empty library', (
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
      ),
    );
    addTearDown(auth.dispose);
    final accounts = ScriptedAccountRepository(
      savedSearches: const [
        SavedSearch(id: 'search-1', name: 'Cameras', query: 'camera'),
      ],
    );
    await pumpApp(tester, authRepository: auth, accountRepository: accounts);

    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved Searches'));
    await tester.pumpAndSettle();
    expect(find.text('Cameras'), findsOneWidget);
    expect(find.text('camera'), findsOneWidget);

    await tester.tap(find.byKey(const Key('saved-search-delete-search-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-delete-saved-search')));
    await tester.pumpAndSettle();
    expect(find.text('No saved searches'), findsOneWidget);
    expect(accounts.savedSearches, isEmpty);
  });

  testWidgets('an administrator company profile hides the company account link', (
    tester,
  ) async {
    AdministratorDirectory.replace({'user-1'});
    addTearDown(() => AdministratorDirectory.replace({}));
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'ALSOOR',
        username: 'alsoor',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
        accountType: 'company',
        isVerified: true,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      adminRepository: const UnavailableAdminRepository(admin: true),
    );
    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-company')), findsNothing);
    expect(find.text('Company account'), findsNothing);
    expect(
      find.text(
        'Administration has verified this account under its verification process.',
      ),
      findsNothing,
    );
    expect(find.text('Recently viewed'), findsNothing);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Notification Settings'), findsOneWidget);
    expect(find.text('Admin Dashboard'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('a restricted account has no general appeal button', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada',
        username: 'ada',
        preferredLanguage: 'en',
        status: 'banned',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(tester, authRepository: auth);
    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-appeal')), findsNothing);
    expect(find.byKey(const Key('profile-row-appeal')), findsNothing);
  });

  testWidgets('profile opens for a guest and again after leaving', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(390, 844));
    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Create Account'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(navItem('Home'));
    await tester.pumpAndSettle();
    await tester.tap(navItem('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Create Account'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a signed-in Arabic profile survives large text and a second open',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final auth = RestoredSessionRepository(
        profile: const UserProfile(
          id: 'user-1',
          displayName: 'عبدالرحمن الشبلاوي',
          username: 'alsoor_member',
          preferredLanguage: 'ar',
          status: 'active',
          suspendedUntil: null,
          bio: 'نبذة طويلة عن الحساب تظهر تحت الاسم دون أن تكسر الشاشة',
          followerCount: 12,
          userNumber: 100245,
        ),
      );
      addTearDown(auth.dispose);
      await pumpApp(
        tester,
        size: const Size(320, 700),
        preferences: {'app.locale': 'ar'},
        authRepository: auth,
        accountRepository: ScriptedAccountRepository(listingCount: 4),
      );
      expect(tester.takeException(), isNull);

      await tester.tap(navItem('حسابي'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile-stats')), findsOneWidget);
      expect(find.byKey(const Key('profile-user-number')), findsOneWidget);
      expect(find.text('لا توجد تقييمات بعد'), findsNothing);
      expect(find.text('الإعجابات'), findsOneWidget);
      expect(find.byKey(const Key('profile-received-likes')), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('profile-received-likes')))
            .data,
        '0',
      );
      expect(tester.takeException(), isNull);

      await tester.tap(navItem('الرئيسية'));
      await tester.pumpAndSettle();
      await tester.tap(navItem('حسابي'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile-stats')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('opening profile does not flash a loading image', (tester) async {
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
    final admin = _HeldAdmin();
    addTearDown(auth.dispose);
    addTearDown(() {
      if (!admin.pending.isCompleted) admin.pending.complete(false);
      AdministratorDirectory.replace({});
    });
    await pumpApp(tester, authRepository: auth, adminRepository: admin);

    await tester.tap(navItem('Profile'));
    await tester.pump();

    expect(find.text('Profile'), findsWidgets);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byKey(const Key('profile-row-recent')), findsOneWidget);
    expect(find.byType(Image), findsNothing);

    AdministratorDirectory.replace({'user-1'});
    admin.pending.complete(true);
    await tester.pump();

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byKey(const Key('profile-row-admin')), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a guest profile opens without an image placeholder', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(navItem('Profile'));
    await tester.pump();

    expect(find.text('Profile'), findsWidgets);
    expect(find.byKey(const Key('profile-sign-in')), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(Image), findsNothing);
  });
}

class _HeldAdmin extends UnavailableAdminRepository {
  _HeldAdmin() : super();

  final pending = Completer<bool?>();

  @override
  Future<bool?> adminRole() => pending.future;
}
