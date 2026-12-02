import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/admin/data/admin_repository.dart';
import 'package:foursale_pro/features/ads/data/public_image_store.dart';
import 'package:foursale_pro/features/stories/data/story_media.dart';
import 'package:foursale_pro/features/stories/data/official_story_repository.dart';
import 'package:foursale_pro/features/stories/presentation/story_design.dart';
import 'package:foursale_pro/features/stories/presentation/story_session.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';

OfficialStory _story(String id, String body) {
  return OfficialStory(
    id: id,
    officialUserId: 'official',
    kind: 'text',
    body: body,
    createdAt: DateTime.utc(2026, 11, 12),
    expiresAt: DateTime.utc(2026, 11, 13),
  );
}

void main() {
  test('story signatures distinguish playable files from WebM', () {
    expect(
      sniffStoryMedia([0xFF, 0xD8, 0xFF, 0xE0]).delivery,
      StoryDelivery.jpeg,
    );
    expect(
      sniffStoryMedia([0x89, 0x50, 0x4E, 0x47, 0, 0, 0, 0]).delivery,
      StoryDelivery.png,
    );
    expect(
      sniffStoryMedia([
        0x52,
        0x49,
        0x46,
        0x46,
        0,
        0,
        0,
        0,
        0x57,
        0x45,
        0x42,
        0x50,
      ]).delivery,
      StoryDelivery.webp,
    );
    expect(
      sniffStoryMedia(Uint8List.fromList('GIF89a'.codeUnits)).delivery,
      StoryDelivery.gif,
    );
    expect(
      sniffStoryMedia([
        0,
        0,
        0,
        0x18,
        0x66,
        0x74,
        0x79,
        0x70,
        0x68,
        0x65,
        0x69,
        0x63,
      ]).transcodeToJpeg,
      isTrue,
    );
    expect(
      sniffStoryMedia([
        0,
        0,
        0,
        0x18,
        0x66,
        0x74,
        0x79,
        0x70,
        0x69,
        0x73,
        0x6F,
        0x6D,
      ]).mime,
      'video/mp4',
    );
    expect(
      sniffStoryMedia([
        0,
        0,
        0,
        0x14,
        0x66,
        0x74,
        0x79,
        0x70,
        0x71,
        0x74,
        0x20,
        0x20,
      ]).mime,
      'video/quicktime',
    );
    expect(
      sniffStoryMedia([
        0,
        0,
        0,
        0x18,
        0x66,
        0x74,
        0x79,
        0x70,
        0x4D,
        0x34,
        0x56,
        0x20,
      ]).mime,
      'video/mp4',
    );
    expect(sniffStoryMedia([0x1A, 0x45, 0xDF, 0xA3]).unsupported, isTrue);
  });

  test('a custom story design round-trips and plain text stays plain', () {
    const plain = StoryDesign.standard;
    expect(plain.pack('مرحبا'), 'مرحبا');
    const custom = StoryDesign(
      typeface: StoryTypeface.kufi,
      size: 40,
      bold: true,
      align: TextAlign.right,
      text: Color(0xFFF4E8D4),
      background: Color(0xFF123524),
      dx: 0.2,
      dy: -0.4,
    );
    final packed = custom.pack('إعلان');
    final unpacked = StoryDesign.unpack(packed);
    expect(unpacked.text, 'إعلان');
    expect(unpacked.design.typeface, StoryTypeface.kufi);
    expect(unpacked.design.bold, isTrue);
    expect(unpacked.design.align, TextAlign.right);
    expect(unpacked.design.size, 40);
    expect(StoryDesign.unpack('قصة قديمة').design.isStandard, isTrue);
  });

  testWidgets('tapping the trailing side opens the next story', (tester) async {
    OfficialStoryRepository.debugLoad = () async => [
      _story('11111111-1111-4111-8111-111111111111', 'الأولى'),
      _story('22222222-2222-4222-8222-222222222222', 'الثانية'),
    ];
    addTearDown(() => OfficialStoryRepository.debugLoad = null);
    await pumpApp(
      tester,
      size: const Size(390, 844),
      initialLocation: AppRoutes.officialStoryPath(
        '11111111-1111-4111-8111-111111111111',
      ),
    );
    expect(find.text('الأولى'), findsOneWidget);
    await tester.tapAt(const Offset(360, 400));
    await tester.pumpAndSettle();
    expect(find.text('الثانية'), findsOneWidget);

    await tester.tapAt(const Offset(20, 400));
    await tester.pumpAndSettle();
    expect(find.text('الأولى'), findsOneWidget);
  });

  testWidgets('the composer previews Arabic text with a chosen background', (
    tester,
  ) async {
    OfficialStoryRepository.debugLoad = () async => const [];
    addTearDown(() => OfficialStoryRepository.debugLoad = null);
    await pumpApp(
      tester,
      initialLocation: AppRoutes.storyComposer,
      adminRepository: const UnavailableAdminRepository(admin: true),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('story-text')), 'عرض خاص');
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('story-font-kufi')));
    await tester.tap(find.byKey(const Key('story-font-kufi')));
    await tester.pump();
    final preview = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('story-preview')),
        matching: find.text('عرض خاص'),
      ),
    );
    expect(preview.style?.fontFamily, 'Diwan Kufi');
    await tester.tap(find.byKey(const Key('story-swatch-background-ff123524')));
    await tester.pump();
    expect(find.text('عرض خاص'), findsWidgets);
    expect(find.byKey(const Key('story-preview')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a cached text story shows it on the next frame', (
    tester,
  ) async {
    StorySession.reset();
    addTearDown(StorySession.reset);
    OfficialStoryRepository.debugLoad = () async => [
      _story('11111111-1111-4111-8111-111111111111', 'الأولى'),
    ];
    addTearDown(() => OfficialStoryRepository.debugLoad = null);
    await pumpApp(tester, size: const Size(390, 844));

    final clock = Stopwatch()..start();
    await tester.tap(find.byKey(const Key('official-story-ring')));
    await tester.pump();
    clock.stop();
    // ignore: avoid_print
    print('cached text story visible in ${clock.elapsedMilliseconds} ms');

    expect(find.text('الأولى'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(clock.elapsedMilliseconds, lessThan(500));
  });

  testWidgets('the story route stays on the story color while it loads', (
    tester,
  ) async {
    StorySession.reset();
    final gate = Completer<List<OfficialStory>>();
    OfficialStoryRepository.debugLoad = () => gate.future;
    addTearDown(() {
      OfficialStoryRepository.debugLoad = null;
      StorySession.reset();
      if (!gate.isCompleted) {
        gate.complete(const []);
      }
    });
    await pumpApp(
      tester,
      initialLocation: AppRoutes.officialStoryPath(
        '11111111-1111-4111-8111-111111111111',
      ),
    );

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
    expect(scaffold.backgroundColor, const Color(0xFF0E1C2F));
    expect(scaffold.backgroundColor, isNot(const Color(0xFFF5F5F7)));
    expect(find.byType(CircularProgressIndicator), findsNothing);

    gate.complete([_story('11111111-1111-4111-8111-111111111111', 'الأولى')]);
    await tester.pump();
    await tester.pump();
    expect(find.text('الأولى'), findsOneWidget);
  });

  testWidgets('a cached image story does not open on a black spinner', (
    tester,
  ) async {
    StorySession.reset();
    final directory = Directory('/tmp/alsoor-story-cache');
    if (directory.existsSync()) directory.deleteSync(recursive: true);
    directory.createSync(recursive: true);
    addTearDown(() async {
      StorySession.reset();
      OfficialStoryRepository.debugLoad = null;
      OfficialStoryRepository.debugSignedMedia = null;
      PublicImageStore.debugDirectory = null;
      PublicImageStore.debugFetch = null;
      if (await directory.exists()) await directory.delete(recursive: true);
    });
    PublicImageStore.debugDirectory = directory;
    PublicImageStore.debugFetch = (_) async => _png;
    const id = '11111111-1111-4111-8111-111111111111';
    final story = OfficialStory(
      id: id,
      officialUserId: 'official',
      kind: 'image',
      body: 'صورة',
      mediaPath: 'stories/photo.png',
      createdAt: DateTime.utc(2026, 11, 12),
      expiresAt: DateTime.utc(2026, 11, 13),
    );
    OfficialStoryRepository.debugLoad = () async => [story];
    const signed =
        'https://example.supabase.co/storage/v1/object/sign/official-stories/stories/photo.png?token=t';
    OfficialStoryRepository.debugSignedMedia = (_) async => signed;
    final file = File('${directory.path}/photo.png');
    file.writeAsBytesSync(_png);
    PublicImageStore.adoptStory(id, file);
    StorySession.remember([story]);
    await pumpApp(tester, size: const Size(390, 844));

    final clock = Stopwatch()..start();
    await tester.tap(find.byKey(const Key('official-story-ring')));
    await tester.pump();
    clock.stop();
    // ignore: avoid_print
    print('cached image story visible in ${clock.elapsedMilliseconds} ms');

    expect(find.text('صورة'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('official-story-view')),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(clock.elapsedMilliseconds, lessThan(500));
  });
}

/// One-pixel PNG. Small enough for the story image cache to decode.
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
