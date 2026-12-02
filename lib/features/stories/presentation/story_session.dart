import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../ads/data/public_image_store.dart';
import '../data/official_story_repository.dart';

/// Stories and players already fetched for the home ring.
///
/// The viewer paints from this cache on its first frame instead of waiting
/// for another round trip, and reuses a prepared player for the open story
/// and its neighbors.
class StorySession {
  StorySession._();

  static List<OfficialStory> stories = const [];
  static final Map<String, VideoPlayerController> videos = {};
  static final Map<String, Future<VideoPlayerController?>> _pending = {};

  static void remember(List<OfficialStory> next) {
    final ids = next.map((story) => story.id).toSet();
    for (final id in videos.keys.toList()) {
      if (ids.contains(id)) continue;
      final controller = videos.remove(id);
      unawaited(controller?.dispose());
    }
    stories = List<OfficialStory>.unmodifiable(next);
  }

  static void reset() {
    for (final controller in videos.values) {
      unawaited(controller.dispose());
    }
    videos.clear();
    _pending.clear();
    stories = const [];
  }

  /// Downloads story images and prepares the opening video without disposing
  /// a player the viewer is already using.
  static Future<void> preload(
    List<OfficialStory> next,
    int index,
    BuildContext context,
  ) async {
    remember(next);
    final testing = WidgetsBinding.instance.runtimeType.toString().contains(
      'TestWidgetsFlutterBinding',
    );
    for (final story in next) {
      if (!context.mounted) return;
      if (!story.isImage || story.mediaPath == null) continue;
      final cached = PublicImageStore.peekStory(story.id);
      if (cached != null) {
        _decode(cached, context, testing);
        continue;
      }
      final url = await OfficialStoryRepository.signedMedia(story.mediaPath);
      if (!context.mounted) return;
      if (url == null) continue;
      final file = await PublicImageStore.ensureStory(story.id, url);
      if (!context.mounted) return;
      if (file != null) _decode(file, context, testing);
    }
    if (index < 0 || index >= next.length) return;
    final opening = next[index];
    if (opening.isVideo && opening.mediaPath != null) {
      unawaited(prepareVideo(opening));
    }
  }

  /// Downloads story images and prepares the video at [index] plus its
  /// neighbors. Image bytes are decoded while the ring is still on screen.
  static Future<void> warm(
    List<OfficialStory> next,
    int index,
    BuildContext context,
  ) async {
    await preload(next, index, context);
    if (!context.mounted) return;
    await retain(next, index);
  }

  static void _decode(File file, BuildContext context, bool testing) {
    if (testing || !context.mounted) return;
    unawaited(
      precacheImage(FileImage(file), context).catchError((Object _) {}),
    );
  }

  /// Keeps players for [index] and the stories beside it. Others are disposed.
  static Future<void> retain(List<OfficialStory> next, int index) async {
    final keep = <String>{};
    for (final neighbor in [index - 1, index, index + 1]) {
      if (neighbor < 0 || neighbor >= next.length) continue;
      final story = next[neighbor];
      keep.add(story.id);
      if (story.isVideo && story.mediaPath != null) {
        unawaited(prepareVideo(story));
      }
    }
    for (final id in videos.keys.toList()) {
      if (keep.contains(id)) continue;
      final controller = videos.remove(id);
      unawaited(controller?.dispose());
    }
  }

  static Future<VideoPlayerController?> prepareVideo(OfficialStory story) {
    final existing = videos[story.id];
    if (existing != null && existing.value.isInitialized) {
      return Future<VideoPlayerController?>.value(existing);
    }
    final pending = _pending[story.id];
    if (pending != null) return pending;
    final created = _open(story);
    _pending[story.id] = created;
    return created;
  }

  static Future<VideoPlayerController?> _open(OfficialStory story) async {
    VideoPlayerController? controller;
    try {
      final url = await OfficialStoryRepository.signedMedia(story.mediaPath);
      if (url == null) return null;
      controller = VideoPlayerController.networkUrl(Uri.parse(url));
      await controller.initialize().timeout(const Duration(seconds: 12));
      await controller.setVolume(1);
      final previous = videos[story.id];
      videos[story.id] = controller;
      if (previous != null && !identical(previous, controller)) {
        unawaited(previous.dispose());
      }
      return controller;
    } catch (_) {
      if (controller != null) await controller.dispose();
      return null;
    } finally {
      _pending.remove(story.id);
    }
  }
}
