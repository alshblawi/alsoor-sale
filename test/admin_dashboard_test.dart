import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:foursale_pro/core/di/app_scope.dart';
import 'package:foursale_pro/core/theme/app_colors.dart';
import 'package:foursale_pro/features/account/domain/account_failure.dart';
import 'package:foursale_pro/features/admin/data/admin_repository.dart';
import 'package:foursale_pro/features/home/data/homepage_copy.dart';
import 'package:foursale_pro/features/home/data/remote_config.dart';
import 'package:foursale_pro/features/admin/presentation/category_image_admin.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/stories/data/official_story_repository.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';

void main() {
  testWidgets('the admin dashboard stays hidden without the server role', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada',
        username: 'ada',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(tester, authRepository: auth);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account Settings'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-row-admin')), findsNothing);
  });

  testWidgets('an authorized admin opens the desk and suspends a user', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada',
        username: 'ada',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    final admin = _ScriptedAdmin();
    await pumpApp(tester, authRepository: auth, adminRepository: admin);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Account Settings'), findsNothing);
    expect(find.text('Delete account'), findsNothing);
    await tester.tap(find.byKey(const Key('profile-row-admin')));
    await tester.pumpAndSettle();
    expect(find.text('Users'), findsOneWidget);
    await tester.tap(find.byKey(const Key('admin-section-users')));
    await tester.pumpAndSettle();
    expect(find.text('Noura'), findsOneWidget);
    expect(find.text('80'), findsOneWidget);
    await tester.tap(find.byKey(const Key('admin-user-actions-user-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suspend'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('admin-reason')), 'Spam');
    await tester.tap(find.byKey(const Key('admin-reason-save')));
    await tester.pumpAndSettle();
    expect(admin.suspended, ['user-2']);
  });

  testWidgets('an administrator profile keeps only the three navigation rows', (
    tester,
  ) async {
    OfficialIdentity.userId = 'user-1';
    addTearDown(() => OfficialIdentity.userId = null);
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'ALSOOR',
        username: 'alsoor',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
        accountType: 'company',
        userNumber: 7,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      adminRepository: _ScriptedAdmin(),
    );
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    final role = tester.widget<Text>(
      find.byKey(const Key('profile-official-role')),
    );
    expect(role.data, 'Administration');
    expect(role.style?.color, const Color(0xFFDC2626));
    expect(role.style?.fontWeight, FontWeight.w800);
    expect(find.text('Company'), findsNothing);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Notification Settings'), findsOneWidget);
    expect(find.text('Admin Dashboard'), findsOneWidget);
    expect(find.text('Digital stores'), findsOneWidget);
    expect(find.text('My Listings'), findsNothing);
    expect(find.text('Recently viewed'), findsNothing);
    expect(find.text('Account Settings'), findsNothing);
    expect(find.text('Delete account'), findsNothing);
    expect(find.byKey(const Key('profile-user-number')), findsNothing);
    expect(find.textContaining('User ID'), findsNothing);
  });

  testWidgets('the dashboard lists the management sections in order', (
    tester,
  ) async {
    final admin = _ScriptedAdmin()..counts = const {'reports': 120};
    await pumpApp(
      tester,
      adminRepository: admin,
      initialLocation: AppRoutes.admin,
    );
    final titles = [
      'Statistics',
      'Advertising Slider',
      'General Notifications',
      'Users',
      'Listings',
      'Reports',
      'Appeals',
      'Companies',
      'Company Documents',
      'Company Licenses',
      'Activity Requiring Review',
      'Advertising Inquiries',
      'Review History',
    ];
    var previous = -1.0;
    for (final title in titles) {
      final top = tester.getTopLeft(find.text(title)).dy;
      expect(top, greaterThan(previous), reason: title);
      previous = top;
    }
    expect(find.text('99+'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.byKey(const Key('admin-badge-listings')), findsOneWidget);
    expect(find.text('Banners'), findsNothing);
    expect(find.text('Posts'), findsNothing);

    await tester.tap(find.byKey(const Key('admin-statistics')));
    await tester.pumpAndSettle();
    expect(find.text('80'), findsNothing);
    await tester.tap(find.byKey(const Key('stats-section-users')));
    await tester.pumpAndSettle();
    expect(find.text('80'), findsOneWidget);
    await tester.tap(find.byKey(const Key('stats-section-verification')));
    await tester.pumpAndSettle();
    expect(find.text('Unavailable'), findsOneWidget);
  });

  testWidgets('category images stay hidden from a non-admin', (tester) async {
    await pumpApp(
      tester,
      initialLocation: AppRoutes.adminSection('category-images'),
    );
    expect(find.text('This account is not an administrator.'), findsOneWidget);
    expect(find.byKey(const Key('admin-category-image-search')), findsNothing);
  });

  testWidgets(
    'an administrator previews, saves, and restores a category image',
    (tester) async {
      final admin = _ScriptedAdmin()
        ..images = const [
          CategoryImageRecord(
            id: 'parent',
            slug: 'vehicles',
            nameEn: 'Vehicles',
            nameAr: 'المركبات',
          ),
          CategoryImageRecord(
            id: 'child',
            slug: 'vehicles-new-cars',
            nameEn: 'New Cars',
            nameAr: 'سيارات جديدة',
            parentId: 'parent',
            parentName: 'Vehicles',
            imagePath: 'parent/old.jpg',
          ),
        ];
      CategoryImageAdminPage.debugPick = () async =>
          (bytes: _png, mime: 'image/png');
      addTearDown(() => CategoryImageAdminPage.debugPick = null);
      await pumpApp(
        tester,
        adminRepository: admin,
        initialLocation: AppRoutes.adminSection('category-images'),
      );

      expect(find.text('Vehicles'), findsOneWidget);
      expect(find.text('New Cars'), findsOneWidget);
      expect(find.text('Vehicles · vehicles-new-cars'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('admin-category-image-search')),
        'missing-query',
      );
      await tester.pump();
      expect(find.text('No categories match your search.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('admin-category-image-search')),
        '',
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const Key('admin-category-image-edit-vehicles')),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextButton>(
              find.byKey(const Key('admin-category-image-save')),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const Key('admin-category-image-choose')));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsWidgets);
      await tester.tap(find.byKey(const Key('admin-category-image-save')));
      await tester.pumpAndSettle();
      expect(admin.savedImages, ['parent:image/png:${_png.length}']);
      expect(find.text('Image saved'), findsOneWidget);

      await tester.tap(
        find.byKey(const Key('admin-category-image-edit-vehicles-new-cars')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('admin-category-image-restore')));
      await tester.pumpAndSettle();
      expect(admin.restoredImages, ['child']);
    },
  );

  testWidgets('an administrator pins and unpins other users listings', (
    tester,
  ) async {
    final admin = _ScriptedAdmin()
      ..listings = const [
        AdminRecord(
          id: 'listing-1',
          title: 'Blue Camry',
          detail: 'Noura',
          status: 'active',
        ),
        AdminRecord(
          id: 'listing-2',
          title: 'City apartment',
          detail: 'Ada',
          status: 'active',
          pinned: true,
        ),
      ];
    await pumpApp(
      tester,
      adminRepository: admin,
      initialLocation: AppRoutes.adminSection('listings'),
    );

    expect(find.text('Blue Camry'), findsOneWidget);
    expect(find.textContaining('Noura'), findsOneWidget);
    expect(find.textContaining('Pinned'), findsOneWidget);
    expect(find.text('Pin'), findsOneWidget);
    expect(find.text('Unpin'), findsOneWidget);

    await tester.tap(find.byKey(const Key('admin-listing-pin-listing-1')));
    await tester.pumpAndSettle();
    expect(admin.pins, ['listing-1:true']);

    await tester.tap(find.byKey(const Key('admin-listing-pin-listing-2')));
    await tester.pumpAndSettle();
    expect(admin.pins, ['listing-1:true', 'listing-2:false']);
    expect(
      tester.getTopLeft(find.text('Blue Camry')).dy,
      lessThan(tester.getTopLeft(find.text('City apartment')).dy),
    );
  });

  testWidgets('listing actions keep each advertisement in place', (
    tester,
  ) async {
    final admin = _ScriptedAdmin()
      ..listings = const [
        AdminRecord(
          id: 'listing-1',
          title: 'Blue Camry',
          detail: 'Noura',
          status: 'active',
        ),
        AdminRecord(
          id: 'listing-2',
          title: 'City apartment',
          detail: 'Ada',
          status: 'suspended',
          pinned: true,
        ),
      ];
    await pumpApp(
      tester,
      adminRepository: admin,
      initialLocation: AppRoutes.adminSection('listings'),
    );
    await tester.tap(find.byKey(const Key('admin-listing-hide-listing-1')));
    await tester.pumpAndSettle();
    expect(admin.moderated, ['listing-1:suspend']);
    expect(find.text('Advertisement hidden.'), findsOneWidget);
    expect(
      find.byKey(const Key('admin-listing-show-listing-1')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('admin-listing-restore-listing-2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admin-restore-dialog')), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(admin.moderated, ['listing-1:suspend']);

    await tester.tap(find.byKey(const Key('admin-listing-restore-listing-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin-restore-confirm')));
    await tester.pumpAndSettle();
    expect(admin.moderated, ['listing-1:suspend', 'listing-2:restore']);
    expect(
      tester.getTopLeft(find.text('Blue Camry')).dy,
      lessThan(tester.getTopLeft(find.text('City apartment')).dy),
    );

    await tester.tap(find.byKey(const Key('admin-listing-show-listing-1')));
    await tester.pumpAndSettle();
    expect(admin.moderated.last, 'listing-1:restore');
    expect(
      find.byKey(const Key('admin-listing-hide-listing-1')),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(find.text('Blue Camry')).dy,
      lessThan(tester.getTopLeft(find.text('City apartment')).dy),
    );
  });

  testWidgets(
    'an administrator saves the homepage headline in both languages',
    (tester) async {
      final copy = _HomepageCopy();
      await pumpApp(
        tester,
        adminRepository: _ScriptedAdmin(),
        homepageCopyRepository: copy,
        initialLocation: AppRoutes.adminSection('homepage'),
      );
      expect(find.text('With ALSOOR, Your Ad Is Easier!'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('homepage-headline-en')),
        'Sell across Kuwait',
      );
      await tester.enterText(
        find.byKey(const Key('homepage-headline-ar')),
        'بيع في الكويت',
      );
      await tester.tap(find.byKey(const Key('homepage-headline-save')));
      await tester.pumpAndSettle();
      expect(copy.saves, 1);
      expect(find.text('Homepage text saved.'), findsOneWidget);

      GoRouter.of(
        tester.element(find.byKey(const Key('homepage-headline-save'))),
      ).go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(find.text('Sell across Kuwait'), findsOneWidget);
      expect(find.text('Featured ads selected for you'), findsNothing);
      expect(find.text('With ALSOOR, Your Ad Is Easier!'), findsNothing);

      final home = tester.element(find.byKey(const Key('home-headline')));
      await AppScope.of(home).localeController.setLocale(const Locale('ar'));
      await tester.pumpAndSettle();
      expect(find.text('بيع في الكويت'), findsOneWidget);
      expect(find.text('إعلانات مميزة مختارة لك'), findsNothing);
      expect(find.text('Sell across Kuwait'), findsNothing);
    },
  );

  testWidgets(
    'the homepage slogan switch saves immediately and restores after a failure',
    (tester) async {
      final remote = _SloganRemote(
        const RemoteConfig(disabledFeatures: {'home_slogan'}),
      );
      final copy = _HomepageCopy();
      await pumpApp(
        tester,
        adminRepository: _ScriptedAdmin(),
        homepageCopyRepository: copy,
        remoteConfig: RemoteConfigController(repository: remote),
        initialLocation: AppRoutes.adminSection('homepage'),
      );

      Switch sloganSwitch() {
        return tester.widget<Switch>(
          find.descendant(
            of: find.byKey(const Key('homepage-slogan-switch')),
            matching: find.byType(Switch),
          ),
        );
      }

      expect(sloganSwitch().value, isFalse);
      final track = Theme.of(
        tester.element(find.byKey(const Key('homepage-slogan-switch'))),
      ).switchTheme.trackColor;
      expect(track?.resolve(const <WidgetState>{}), AppColors.controlInactive);

      await tester.tap(find.byKey(const Key('homepage-slogan-switch')));
      await tester.pump();
      expect(sloganSwitch().value, isTrue);
      await tester.pumpAndSettle();
      expect(remote.saves, 1);
      expect(remote.current.homeSloganVisible, isTrue);
      expect(remote.current.maintenance, isFalse);
      expect(
        track?.resolve(const {WidgetState.selected}),
        AppColors.controlActive,
      );

      remote.fail = true;
      await tester.tap(find.byKey(const Key('homepage-slogan-switch')));
      await tester.pumpAndSettle();
      expect(sloganSwitch().value, isTrue);
      expect(find.byKey(const Key('homepage-slogan-error')), findsOneWidget);
      expect(remote.current.homeSloganVisible, isTrue);

      await tester.enterText(
        find.byKey(const Key('homepage-headline-en')),
        'Sell across Kuwait',
      );
      await tester.enterText(
        find.byKey(const Key('homepage-headline-ar')),
        'بيع في الكويت',
      );
      await tester.tap(find.byKey(const Key('homepage-headline-save')));
      await tester.pumpAndSettle();
      expect(copy.saves, 1);
      expect(remote.saves, 1);
    },
  );

  testWidgets('an administrator confirms before deleting a pinned listing', (
    tester,
  ) async {
    final admin = _ScriptedAdmin()
      ..listings = const [
        AdminRecord(
          id: 'listing-2',
          title: 'City apartment',
          detail: 'Ada',
          status: 'active',
          pinned: true,
        ),
      ];
    await pumpApp(
      tester,
      adminRepository: admin,
      initialLocation: AppRoutes.adminSection('listings'),
    );

    await tester.tap(find.byKey(const Key('admin-listing-delete-listing-2')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('delete-advertisement-dialog')),
      findsOneWidget,
    );
    expect(find.text('Delete this advertisement?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(admin.moderated, isEmpty);

    await tester.tap(find.byKey(const Key('admin-listing-delete-listing-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete-advertisement-confirm')));
    await tester.pumpAndSettle();
    expect(admin.moderated, ['listing-2:remove']);
  });

  testWidgets('a normal account cannot open listing administration', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada',
        username: 'ada',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      initialLocation: AppRoutes.adminSection('listings'),
    );
    expect(find.text('This account is not an administrator.'), findsOneWidget);
    expect(find.byKey(const Key('admin-listing-pin-listing-1')), findsNothing);
    expect(find.text('Pin'), findsNothing);
  });

  testWidgets('an invalid category image is rejected before upload', (
    tester,
  ) async {
    final admin = _ScriptedAdmin()
      ..images = const [
        CategoryImageRecord(
          id: 'parent',
          slug: 'vehicles',
          nameEn: 'Vehicles',
          nameAr: 'المركبات',
        ),
      ];
    CategoryImageAdminPage.debugPick = () async =>
        (bytes: Uint8List.fromList(const [1, 2, 3, 4]), mime: 'image/gif');
    addTearDown(() => CategoryImageAdminPage.debugPick = null);
    await pumpApp(
      tester,
      adminRepository: admin,
      initialLocation: AppRoutes.adminSection('category-images'),
    );
    await tester.tap(
      find.byKey(const Key('admin-category-image-edit-vehicles')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin-category-image-choose')));
    await tester.pumpAndSettle();
    expect(
      find.text('Use a JPG, PNG, or WEBP image up to 5 MB.'),
      findsOneWidget,
    );
    expect(admin.savedImages, isEmpty);
    expect(
      tester
          .widget<TextButton>(
            find.byKey(const Key('admin-category-image-save')),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('statistics opens as six collapsed sections', (tester) async {
    await pumpApp(
      tester,
      adminRepository: _ScriptedAdmin(),
      initialLocation: AppRoutes.adminSection('stats'),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('stats-section-users')), findsOneWidget);
    expect(find.byKey(const Key('stats-section-verification')), findsOneWidget);
    expect(find.byKey(const Key('stats-section-listings')), findsOneWidget);
    expect(find.byKey(const Key('stats-section-moderation')), findsOneWidget);
    expect(find.byKey(const Key('stats-section-banners')), findsOneWidget);
    expect(find.byKey(const Key('stats-section-stories')), findsOneWidget);
    expect(find.text('Today'), findsNothing);
    expect(find.text('Last 7 days'), findsNothing);
    expect(find.text('Total Users'), findsNothing);

    await tester.tap(find.byKey(const Key('stats-section-users')));
    await tester.pumpAndSettle();
    expect(find.text('Total Users'), findsOneWidget);
    expect(find.text('80'), findsOneWidget);
    expect(find.text('Verified Users'), findsOneWidget);
    expect(find.text('Unverified Users'), findsOneWidget);

    await tester.tap(find.byKey(const Key('stats-section-moderation')));
    await tester.pumpAndSettle();
    expect(find.text('Total Users'), findsOneWidget);
    expect(
      find.text('No statistics have been selected for this section yet.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('stats-section-users')));
    await tester.pumpAndSettle();
    expect(find.text('Total Users'), findsNothing);
  });

  testWidgets('an administrator finds an account by user number', (
    tester,
  ) async {
    final admin = _ScriptedAdmin();
    await pumpApp(
      tester,
      adminRepository: admin,
      initialLocation: AppRoutes.adminSection('users'),
      preferences: const {'app.locale': 'ar'},
    );
    await tester.pumpAndSettle();

    expect(find.text('البحث برقم المستخدم'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('admin-user-number-search')),
      '999',
    );
    await tester.tap(find.byKey(const Key('admin-user-number-submit')));
    await tester.pumpAndSettle();
    expect(find.text('لم يتم العثور على المستخدم'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('admin-user-number-search')),
      '001042',
    );
    await tester.tap(find.byKey(const Key('admin-user-number-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Noura'), findsWidgets);
    expect(find.textContaining('1042'), findsWidgets);
    expect(find.text('Camry'), findsOneWidget);
    expect(find.text('Other car'), findsNothing);
    expect(find.text('توثيق الحساب'), findsNothing);
    expect(find.byKey(const Key('admin-verify-account')), findsNothing);
    expect(find.byKey(const Key('admin-user-verified-badge')), findsNothing);
    expect(admin.verifiedAccounts, isEmpty);
  });

  testWidgets('an already verified account cannot be verified again', (
    tester,
  ) async {
    await pumpApp(
      tester,
      adminRepository: _ScriptedAdmin(),
      initialLocation: AppRoutes.adminUser(7),
      preferences: const {'app.locale': 'ar'},
    );
    await tester.pumpAndSettle();
    expect(find.text('Lina'), findsOneWidget);
    expect(find.text('الحساب موثّق'), findsNothing);
    expect(find.byKey(const Key('admin-verify-account')), findsNothing);
    expect(find.byKey(const Key('admin-user-verified-badge')), findsNothing);
    expect(find.text('Camry'), findsNothing);
  });

  testWidgets('user number lookup shows an error and can be retried', (
    tester,
  ) async {
    final admin = _ScriptedAdmin()..lookupError = true;
    await pumpApp(
      tester,
      adminRepository: admin,
      initialLocation: AppRoutes.adminSection('users'),
    );
    await tester.enterText(
      find.byKey(const Key('admin-user-number-search')),
      '1042',
    );
    await tester.tap(find.byKey(const Key('admin-user-number-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admin-user-number-retry')), findsOneWidget);

    admin.lookupError = false;
    await tester.tap(find.byKey(const Key('admin-user-number-retry')));
    await tester.pumpAndSettle();
    expect(find.text('Camry'), findsOneWidget);
  });
}

class _ScriptedAdmin implements AdminRepository {
  final suspended = <String>[];
  final pins = <String>[];
  final moderated = <String>[];
  final verifiedAccounts = <String>[];
  var lookupError = false;
  var images = <CategoryImageRecord>[];
  var listings = const <AdminRecord>[];
  final savedImages = <String>[];
  final restoredImages = <String>[];

  @override
  Future<bool> currentUserIsAdmin() async => true;

  @override
  Future<bool?> adminRole() async => true;

  @override
  Future<void> setListingPin({
    required String listingId,
    required bool pinned,
  }) async {
    pins.add('$listingId:$pinned');
  }

  @override
  Future<Map<String, Object?>> dashboardStats() async => const {};

  @override
  Future<AdminUserDirectory> searchUserDirectory({
    required String query,
    String? accountType,
    bool? verified,
    String? status,
    required int limit,
    required int offset,
  }) async {
    return AdminUserDirectory(
      total: 80,
      matched: 1,
      users: const [
        AdminUser(
          id: 'user-2',
          name: 'Noura',
          status: 'active',
          userNumber: 1042,
        ),
      ],
    );
  }

  @override
  Future<Map<String, int>> pendingCounts() async => counts;

  var counts = const <String, int>{};

  @override
  Future<AdminStatistics> statistics({
    required DateTime from,
    required DateTime to,
  }) async {
    return const AdminStatistics(
      usersTotal: 80,
      usersVerified: 3,
      usersUnverified: 77,
      verificationTotal: 4,
      verifiedIndividuals: null,
      listingsTotal: 12,
      listingsActive: 9,
      bannersTotal: 1,
      bannersActive: 1,
      storiesAvailable: false,
    );
  }

  @override
  Future<List<AdminRecord>> searchUsers(String query) async => const [
    AdminRecord(id: 'user-2', title: 'Noura', status: 'active'),
  ];

  @override
  Future<void> setUserStatus({
    required String userId,
    required String status,
    required String reason,
    DateTime? suspendedUntil,
  }) async {
    suspended.add(userId);
  }

  @override
  Future<List<AdminRecord>> searchListings(String query) async => listings;

  @override
  Future<void> moderateListing({
    required String listingId,
    required String action,
    String? reason,
  }) async {
    moderated.add('$listingId:$action');
  }

  @override
  Future<List<AdminRecord>> fetchCategories() async => const [];

  @override
  Future<void> setCategoryActive({
    required String id,
    required bool active,
  }) async {}

  @override
  Future<List<CategoryImageRecord>> fetchCategoryImages() async => images;

  @override
  Future<void> saveCategoryImage({
    required String categoryId,
    required Uint8List bytes,
    required String mime,
  }) async {
    savedImages.add('$categoryId:$mime:${bytes.length}');
  }

  @override
  Future<void> restoreCategoryImage({required String categoryId}) async {
    restoredImages.add(categoryId);
  }

  @override
  Future<void> addSubcategory({
    required String parentId,
    required String slug,
    required String nameEn,
    required String nameAr,
  }) async {}

  @override
  Future<List<AdminRecord>> fetchCompanies() async => const [];

  @override
  Future<void> reviewCompany({
    required String companyId,
    required String decision,
    String? reason,
  }) async {}

  @override
  Future<void> setCompanyVerified({
    required String companyId,
    required bool verified,
  }) async {}

  @override
  Future<void> setProfileVerified({
    required String userId,
    required bool verified,
  }) async {}

  @override
  Future<String?> profilePhone(String userId) async => null;

  @override
  Future<AdminUserAccount?> lookupUserByNumber(String query) async {
    if (lookupError) {
      throw const AccountFailure(AccountFailureKind.network);
    }
    final digits = query.trim().replaceFirst(RegExp(r'^0+'), '');
    final number = int.tryParse(digits);
    if (number == 1042) {
      return AdminUserAccount(
        id: 'user-2',
        name: 'Noura',
        userNumber: 1042,
        accountType: 'personal',
        status: 'active',
        verified: verifiedAccounts.contains('user-2'),
        listingCount: 1,
        createdAt: DateTime.utc(2024, 3, 1),
      );
    }
    if (number == 7) {
      return const AdminUserAccount(
        id: 'user-7',
        name: 'Lina',
        userNumber: 7,
        accountType: 'personal',
        status: 'active',
        verified: true,
        listingCount: 0,
      );
    }
    return null;
  }

  @override
  Future<AdminUserListingPage> userListings({
    required String userId,
    required int userNumber,
    required int limit,
    required int offset,
  }) async {
    if (userId != 'user-2' || userNumber != 1042) {
      return const AdminUserListingPage(listings: [], total: 0);
    }
    return const AdminUserListingPage(
      total: 1,
      listings: [
        AdminUserListing(
          id: 'listing-2',
          listingNumber: 88,
          title: 'Camry',
          priceKwd: 2500,
          status: 'active',
        ),
      ],
    );
  }

  @override
  Future<AdminVerificationResult> verifyAccountByNumber({
    required String userId,
    required int userNumber,
  }) async {
    if (userId != 'user-2' || userNumber != 1042) {
      throw const AccountFailure(AccountFailureKind.notFound);
    }
    verifiedAccounts.add(userId);
    return const AdminVerificationResult(
      verified: true,
      alreadyVerified: false,
    );
  }

  @override
  Future<List<AdminRecord>> fetchCompanyDocuments() async => const [];

  @override
  Future<void> reviewCompanyDocument({
    required String documentId,
    required bool approve,
  }) async {}

  @override
  Future<List<AdminRecord>> fetchCompanyLicenses() async => const [];

  @override
  Future<void> reviewCompanyLicense({
    required String licenseId,
    required bool approve,
  }) async {}

  @override
  Future<List<AdminRecord>> fetchCompanyStaff(String companyId) async =>
      const [];

  @override
  Future<List<AdminRecord>> fetchJobApplications() async => const [];

  @override
  Future<void> setJobApplicationStatus({
    required String applicationId,
    required String status,
  }) async {}

  @override
  Future<List<AdminRecord>> fetchReports({
    String query = '',
    String status = '',
    int limit = 20,
    int offset = 0,
  }) async => const [];

  @override
  Future<void> updateReport({
    required String reportId,
    required String status,
  }) async {}

  @override
  Future<List<AdminRecord>> fetchAppeals({
    String query = '',
    String status = '',
    int limit = 20,
    int offset = 0,
  }) async => const [];

  @override
  Future<void> reviewAppeal({
    required String appealId,
    required bool accept,
    required String response,
  }) async {}

  @override
  Future<List<AdminRecord>> fetchCases({
    String query = '',
    String status = '',
    int limit = 20,
    int offset = 0,
  }) async => const [];

  @override
  Future<void> setCaseStatus({
    required String caseId,
    required String status,
  }) async {}

  @override
  Future<List<AdminRecord>> fetchFraudFlags() async => const [];

  @override
  Future<void> reviewFraudFlag({
    required String flagId,
    required bool confirm,
  }) async {}

  @override
  Future<List<AdminRecord>> fetchBanners() async => const [];

  @override
  Future<void> setBannerActive({
    required String bannerId,
    required bool active,
  }) async {}

  @override
  Future<BannerDraft?> fetchBanner(String id) async => null;

  @override
  Future<void> saveBanner(BannerDraft draft) async {}

  @override
  Future<void> deleteBanner(String id) async {}

  @override
  Future<List<FullscreenAdRecord>> fetchFullscreenAds() async => const [];

  @override
  Future<void> saveFullscreenAd(FullscreenAdDraft draft) async {}

  @override
  Future<void> deleteFullscreenAd(String id) async {}

  @override
  Future<int> publishAnnouncement({
    required String titleEn,
    required String titleAr,
    String? bodyEn,
    String? bodyAr,
    String? language,
    String? accountType,
    String? countryId,
    String? userId,
    String? companyId,
  }) async => 0;

  @override
  Future<List<AdminRecord>> fetchAnnouncements() async => const [];

  @override
  Future<List<AdminRecord>> fetchSettings() async => const [];

  @override
  Future<void> setSetting({required String key, required int value}) async {}

  @override
  Future<List<AdminRecord>> fetchServices() async => const [];

  @override
  Future<void> setService({
    required String key,
    required bool enabled,
    required num price,
    required String currency,
  }) async {}

  @override
  Future<List<AdminRecord>> fetchAuditLog() async => const [];
}

final _png = Uint8List.fromList(const [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

class _SloganRemote implements RemoteConfigRepository {
  _SloganRemote(this.current);

  RemoteConfig current;
  var fail = false;
  var saves = 0;

  @override
  Future<RemoteConfig?> fetch() async => current;

  @override
  Future<void> save(RemoteConfig config) async {
    if (fail) throw StateError('offline');
    saves += 1;
    current = config;
  }
}

class _HomepageCopy implements HomepageCopyRepository {
  HomepageCopy? current;
  var saves = 0;

  @override
  Future<HomepageCopy?> fetch() async => current;

  @override
  Future<void> save({
    required String headlineEn,
    required String headlineAr,
  }) async {
    saves += 1;
    current = HomepageCopy(headlineEn: headlineEn, headlineAr: headlineAr);
  }
}
