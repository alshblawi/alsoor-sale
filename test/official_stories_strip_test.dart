import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/admin/data/admin_repository.dart';
import 'package:foursale_pro/features/ads/data/public_image_store.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/stories/data/official_story_repository.dart';
import 'package:foursale_pro/features/stories/presentation/story_session.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    OfficialStoryRepository.debugReset();
    PublicImageStore.debugDirectory = null;
    PublicImageStore.debugFetch = null;
    StorySession.reset();
  });

  testWidgets('one, two, three, and five stories sit in one row', (
    tester,
  ) async {
    for (final count in [1, 2, 3, 5]) {
      final stories = [for (var i = 0; i < count; i++) _story(i)];
      OfficialStoryRepository.debugLoad = () async => stories;
      await _openHome(tester, const Size(390, 844));

      expect(find.text('Story'), findsNWidgets(count));
      expect(find.byKey(const Key('official-stories-row')), findsOneWidget);
      _expectSideBySide(tester, stories);
      for (final story in stories) {
        expect(find.text(story.body), findsNothing);
      }

      await tester.tap(find.byKey(Key('official-story-${stories.last.id}')));
      await tester.pumpAndSettle();
      expect(find.text(stories.last.body), findsOneWidget);
    }
  });

  testWidgets('five stories scroll on a narrow phone and fit on a tablet', (
    tester,
  ) async {
    final stories = [for (var i = 0; i < 5; i++) _story(i)];
    OfficialStoryRepository.debugLoad = () async => stories;

    await _openHome(tester, const Size(320, 700));
    expect(_extent(tester), greaterThan(0));
    expect(find.text('Story'), findsNWidgets(5));
    final hidden = tester.getTopLeft(
      find.byKey(const Key('official-story-story-4')),
    );
    expect(hidden.dx, greaterThan(320));

    await tester.drag(
      find.byKey(const Key('official-stories-row')),
      const Offset(-160, 0),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const Key('official-story-story-4'))).dx,
      lessThan(320),
    );

    await _openHome(tester, const Size(834, 1112));
    expect(_extent(tester), 0);
    _expectSideBySide(tester, stories);

    await _openHome(tester, const Size(1280, 800));
    expect(_extent(tester), 0);
    _expectSideBySide(tester, stories);
  });

  testWidgets('a published story appears in the row without restarting', (
    tester,
  ) async {
    final first = _story(0);
    var stories = [first];
    OfficialStoryRepository.debugLoad = () async => stories;
    await pumpApp(tester, size: const Size(390, 844));
    await tester.pumpAndSettle();
    expect(find.text('Story'), findsOneWidget);

    stories = [first, _story(1)];
    StoryRefresh.instance.ping();
    await tester.pumpAndSettle();

    expect(find.text('Story'), findsNWidgets(2));
    _expectSideBySide(tester, stories);
    expect(find.text('Offer 1'), findsNothing);
  });

  testWidgets('an administrator still adds a story from the first circle', (
    tester,
  ) async {
    OfficialStoryRepository.debugLoad = () async => [_story(0), _story(1)];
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

    expect(find.text('Story'), findsNWidgets(2));
    expect(find.byKey(const Key('official-story-add')), findsOneWidget);
    await tester.tap(find.byKey(const Key('official-story-add')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('story-publish')), findsOneWidget);
  });

  testWidgets('a remote publish appears once, with its preview', (
    tester,
  ) async {
    final directory = Directory('/tmp/alsoor-story-row');
    if (directory.existsSync()) directory.deleteSync(recursive: true);
    directory.createSync(recursive: true);
    addTearDown(() async {
      if (await directory.exists()) await directory.delete(recursive: true);
    });
    PublicImageStore.debugDirectory = directory;
    PublicImageStore.debugFetch = (_) async => _png;
    OfficialStoryRepository.debugSignedMedia = (_) async =>
        'https://example.supabase.co/storage/v1/object/sign/official-stories/stories/photo.png?token=t';
    final preview = File('${directory.path}/photo.png');
    preview.writeAsBytesSync(_png);
    PublicImageStore.adoptStory(_imageId, preview);

    final first = _story(0);
    final image = _imageStory();
    var stories = <OfficialStory>[first];
    var loads = 0;
    OfficialStoryRepository.debugLoad = () async {
      loads += 1;
      return stories;
    };
    await pumpApp(tester, size: const Size(390, 844));
    await tester.pumpAndSettle();
    expect(find.text('Story'), findsOneWidget);
    final before = loads;

    stories = [first, first, image];
    StoryRefresh.instance.noteRemote();
    StoryRefresh.instance.noteRemote();
    await tester.pump();
    expect(find.byKey(const Key('official-story-$_imageId')), findsNothing);
    expect(loads, before);

    await tester.pump(StoryRefresh.remoteDelay);
    await tester.pumpAndSettle();

    expect(loads, before + 1);
    expect(find.text('Story'), findsNWidgets(2));
    expect(find.byKey(const Key('official-story-story-0')), findsOneWidget);
    expect(find.byKey(const Key('official-story-$_imageId')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('official-story-$_imageId')),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
    final ring = _ringDecoration(tester, 'official-story-$_imageId');
    expect(ring.gradient, isNotNull);
  });

  testWidgets('watching a story clears its unread ring immediately', (
    tester,
  ) async {
    OfficialStoryRepository.debugLoad = () async => [_story(0)];
    await pumpApp(tester, size: const Size(390, 844));
    await tester.pumpAndSettle();
    expect(
      _ringDecoration(tester, 'official-story-story-0').gradient,
      isNotNull,
    );

    await OfficialStoryRepository.recordView('story-0');
    await tester.pumpAndSettle();

    final ring = _ringDecoration(tester, 'official-story-story-0');
    expect(ring.gradient, isNull);
    expect(ring.border, isNotNull);
  });

  testWidgets('a deleted story leaves the row on the next refresh', (
    tester,
  ) async {
    final first = _story(0);
    final second = _story(1);
    var stories = [first, second];
    OfficialStoryRepository.debugLoad = () async => stories;
    await pumpApp(tester, size: const Size(390, 844));
    await tester.pumpAndSettle();
    expect(find.text('Story'), findsNWidgets(2));

    stories = [first];
    StoryRefresh.instance.ping();
    await tester.pumpAndSettle();

    expect(find.text('Story'), findsOneWidget);
    expect(find.byKey(const Key('official-story-story-1')), findsNothing);
  });
}

BoxDecoration _ringDecoration(WidgetTester tester, String key) {
  return tester
          .widget<Container>(
            find.descendant(
              of: find.byKey(Key(key)),
              matching: find.byType(Container),
            ),
          )
          .decoration!
      as BoxDecoration;
}

const _imageId = '11111111-1111-4111-8111-111111111111';

OfficialStory _story(int index) {
  return OfficialStory(
    id: 'story-$index',
    officialUserId: 'official',
    kind: 'text',
    body: 'Offer $index',
    createdAt: DateTime.utc(2026, 11, 12, 0, index),
    expiresAt: DateTime.utc(2026, 11, 13),
  );
}

OfficialStory _imageStory() {
  return OfficialStory(
    id: _imageId,
    officialUserId: 'official',
    kind: 'image',
    body: 'Photo',
    mediaPath: 'stories/photo.png',
    createdAt: DateTime.utc(2026, 11, 12, 1),
    expiresAt: DateTime.utc(2026, 11, 13),
  );
}

final Uint8List _png = Uint8List.fromList(const [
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

void _expectSideBySide(WidgetTester tester, List<OfficialStory> stories) {
  final labels = tester.widgetList<Text>(find.text('Story')).toList();
  expect(labels, hasLength(stories.length));
  TextStyle? style;
  double? top;
  double? previous;
  for (final story in stories) {
    final thumb = tester.getRect(find.byKey(Key('official-story-${story.id}')));
    final label = tester.getRect(
      find.descendant(
        of: find.byKey(Key('official-story-${story.id}')),
        matching: find.text('Story'),
      ),
    );
    expect(label.center.dx, closeTo(thumb.center.dx, 1));
    expect(label.top, greaterThan(thumb.top + 60));
    final painted = tester.widget<Text>(
      find.descendant(
        of: find.byKey(Key('official-story-${story.id}')),
        matching: find.text('Story'),
      ),
    );
    style ??= painted.style;
    expect(painted.style?.fontSize, style?.fontSize);
    expect(painted.style?.fontWeight, style?.fontWeight);
    expect(painted.data, 'Story');
    top ??= thumb.top;
    expect(thumb.top, closeTo(top, 1));
    if (previous != null) {
      expect(thumb.left, greaterThan(previous + 60));
    }
    previous = thumb.left;
  }
}

Future<void> _openHome(WidgetTester tester, Size size) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpApp(tester, size: size);
  await tester.pumpAndSettle();
}

double _extent(WidgetTester tester) {
  final state = tester.state<ScrollableState>(
    find.descendant(
      of: find.byKey(const Key('official-stories-row')),
      matching: find.byType(Scrollable),
    ),
  );
  return state.position.maxScrollExtent;
}
