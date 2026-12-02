import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/admin/data/admin_repository.dart';
import 'package:foursale_pro/features/ads/data/public_image_store.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/home/data/home_snapshot.dart';
import 'package:foursale_pro/features/stories/data/official_story_repository.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:foursale_pro/shared/widgets/blue_verified_badge.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('public images stay on disk and signed urls are not cached', () async {
    final directory = await Directory.systemTemp.createTemp('alsoor-images');
    addTearDown(() async {
      PublicImageStore.debugDirectory = null;
      PublicImageStore.debugFetch = null;
      HomeSnapshot.ads.clear();
      HomeSnapshot.banners.clear();
      if (await directory.exists()) await directory.delete(recursive: true);
    });
    PublicImageStore.debugDirectory = directory;
    var downloads = 0;
    PublicImageStore.debugFetch = (uri) async {
      downloads += 1;
      return Uint8List.fromList(const [1, 2, 3, 4]);
    };
    const url =
        'https://example.supabase.co/storage/v1/object/public/listing-images/a/photo.jpg?width=200';
    final first = await PublicImageStore.ensure(url);
    final second = await PublicImageStore.ensure(url);
    expect(downloads, 1);
    expect(first, isNotNull);
    expect(second?.path, first?.path);
    expect(PublicImageStore.peek(url), isNotNull);

    const signed =
        'https://example.supabase.co/storage/v1/object/sign/listing-images/a/photo.jpg?token=secret';
    expect(await PublicImageStore.ensure(signed), isNull);
    expect(downloads, 1);

    await PublicImageStore.forget(url);
    expect(PublicImageStore.peek(url), isNull);
    expect(await first!.exists(), isFalse);
  });

  testWidgets('the official story ring sits above the home headline', (
    tester,
  ) async {
    final story = OfficialStory(
      id: 'story-1',
      officialUserId: 'official',
      kind: 'text',
      body: 'Hello from ALSOOR',
      createdAt: DateTime.utc(2026, 11, 12),
      expiresAt: DateTime.utc(2026, 11, 13),
    );
    OfficialStoryRepository.debugLoad = () async => [story];
    addTearDown(() => OfficialStoryRepository.debugLoad = null);
    await pumpApp(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('official-story-ring')), findsOneWidget);
    expect(find.text('ALSOOR'), findsNothing);
    expect(find.text('Story'), findsOneWidget);
    expect(find.text('Hello from ALSOOR'), findsNothing);
    final ring = tester.getTopLeft(
      find.byKey(const Key('official-story-ring')),
    );
    final language = tester.getBottomLeft(
      find.byKey(const Key('home-theme')),
    );
    final headline = tester.getTopLeft(find.byKey(const Key('home-headline')));
    expect(ring.dy, greaterThanOrEqualTo(language.dy));
    expect(ring.dy, lessThan(headline.dy));
    expect(ring.dx, lessThan(80));
  });

  testWidgets('the story ring stays on the physical left in Arabic', (
    tester,
  ) async {
    OfficialStoryRepository.debugLoad = () async => const [];
    addTearDown(() => OfficialStoryRepository.debugLoad = null);
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'admin-1',
        displayName: 'ALSOOR',
        username: 'alsoor',
        preferredLanguage: 'ar',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar'},
      authRepository: auth,
      adminRepository: const UnavailableAdminRepository(admin: true),
    );
    await tester.pumpAndSettle();

    final ring = tester.getTopLeft(
      find.byKey(const Key('official-story-ring')),
    );
    expect(ring.dx, lessThan(80));
    expect(find.byKey(const Key('official-story-add')), findsOneWidget);
    expect(find.text('السور'), findsNothing);
  });

  testWidgets('a failed story image shows an error instead of spinning', (
    tester,
  ) async {
    final story = OfficialStory(
      id: '11111111-1111-4111-8111-111111111111',
      officialUserId: 'official',
      kind: 'image',
      mediaPath: 'stories/photo.jpg',
      createdAt: DateTime.utc(2026, 11, 12),
      expiresAt: DateTime.utc(2026, 11, 13),
    );
    OfficialStoryRepository.debugLoad = () async => [story];
    OfficialStoryRepository.debugSignedMedia = (_) async => null;
    addTearDown(() {
      OfficialStoryRepository.debugLoad = null;
      OfficialStoryRepository.debugSignedMedia = null;
    });
    await pumpApp(
      tester,
      initialLocation: AppRoutes.officialStoryPath(story.id),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('story-media-error')), findsOneWidget);
    expect(find.byKey(const Key('story-media-retry')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('an administrator sees the story add button', (tester) async {
    OfficialStoryRepository.debugLoad = () async => const [];
    addTearDown(() => OfficialStoryRepository.debugLoad = null);
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'admin-1',
        displayName: 'ALSOOR',
        username: 'alsoor',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      adminRepository: const UnavailableAdminRepository(admin: true),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('official-story-add')), findsOneWidget);
    await tester.tap(find.byKey(const Key('official-story-add')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('story-text')), findsOneWidget);
    expect(find.byKey(const Key('story-pick-photo')), findsOneWidget);
    expect(find.byKey(const Key('story-pick-video')), findsOneWidget);
    expect(find.byKey(const Key('story-publish')), findsOneWidget);
  });

  testWidgets('a story can be liked without showing a count', (tester) async {
    final story = OfficialStory(
      id: '11111111-1111-4111-8111-111111111111',
      officialUserId: 'official',
      kind: 'text',
      body: 'Hello from ALSOOR',
      createdAt: DateTime.utc(2026, 11, 12),
      expiresAt: DateTime.utc(2026, 11, 13),
    );
    OfficialStoryRepository.debugLoad = () async => [story];
    addTearDown(() => OfficialStoryRepository.debugLoad = null);
    await pumpApp(
      tester,
      initialLocation: AppRoutes.officialStoryPath(story.id),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hello from ALSOOR'), findsOneWidget);
    expect(find.byKey(const Key('story-like')), findsOneWidget);
    expect(find.byKey(const Key('story-viewer-count')), findsNothing);
    expect(find.text('Viewers'), findsNothing);
    await tester.tap(find.byKey(const Key('story-like')));
    await tester.pump();
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    expect(find.textContaining(RegExp(r'^\d+$')), findsNothing);
  });

  testWidgets('a company verification seal is gold', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: BlueVerifiedBadge(company: true))),
    );
    expect(find.byKey(const Key('gold-verified-badge')), findsOneWidget);
    expect(find.byKey(const Key('blue-verified-badge')), findsNothing);
  });

  test('story notifications open the story and posts were not added', () {
    expect(
      AppRoutes.noticePath(entityType: 'official_story', entityId: 'story-1'),
      '/story/story-1',
    );
    expect(AppRoutes.noticePath(entityType: 'post', entityId: '1'), isNull);
    final menu = File(
      'lib/features/account/presentation/home_sidebar.dart',
    ).readAsStringSync();
    expect(menu.contains('المنشورات'), isFalse);
    expect(menu.contains('منشورات السور'), isFalse);
    final wording = File(
      'supabase/migrations/20261112200000_verification_live_and_wording.sql',
    ).readAsStringSync();
    expect(
      wording,
      contains('Congratulations, your account has been verified'),
    );
    expect(wording, contains('مبروك، تم توثيق حسابك'));
    expect(wording, contains('Your verification was removed'));
    expect(wording, contains('تمت إزالة التوثيق'));
  });
}
