import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

import '../../../core/cache/recent_value.dart';
import 'story_media.dart';

/// One active official ALSOOR story. Viewer totals are never part of this row.
class OfficialStory {
  const OfficialStory({
    required this.id,
    required this.officialUserId,
    required this.kind,
    required this.createdAt,
    required this.expiresAt,
    this.body = '',
    this.mediaPath,
    this.liked = false,
    this.seen = false,
  });

  final String id;
  final String officialUserId;
  final String kind;
  final String body;
  final String? mediaPath;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool liked;
  final bool seen;

  bool get isImage => kind == 'image';
  bool get isVideo => kind == 'video';

  OfficialStory copyWith({bool? seen}) {
    return OfficialStory(
      id: id,
      officialUserId: officialUserId,
      kind: kind,
      createdAt: createdAt,
      expiresAt: expiresAt,
      body: body,
      mediaPath: mediaPath,
      liked: liked,
      seen: seen ?? this.seen,
    );
  }
}

enum StoryProblem { tooLarge, tooLong, unavailable, unsupported, failed }

class StoryProblemException implements Exception {
  const StoryProblemException(this.problem);

  final StoryProblem problem;
}

/// Asks the home strip to reload after a story is published, deleted, or due.
class StoryRefresh extends ChangeNotifier {
  StoryRefresh._();

  static final instance = StoryRefresh._();
  static const remoteDelay = Duration(milliseconds: 400);

  Timer? _remote;

  /// Drops the cached active list and reloads every listening surface.
  void ping() {
    _remote?.cancel();
    _remote = null;
    OfficialStoryRepository.forgetActive();
    notifyListeners();
  }

  /// Reloads from the current cache. Used when only the seen ring changed.
  void reveal() => notifyListeners();

  /// Coalesces realtime publish, delete, and reconnect signals into one reload.
  void noteRemote() {
    _remote?.cancel();
    _remote = Timer(remoteDelay, ping);
  }

  void cancelPending() {
    _remote?.cancel();
    _remote = null;
  }
}

/// The designated ALSOOR account, resolved by the server.
class OfficialIdentity {
  OfficialIdentity._();

  static String? userId;

  static bool isOfficialUser(String? id) =>
      id != null && id.isNotEmpty && id == userId;

  static Future<void> refresh(SupabaseClient client) async {
    userId =
        await _id(client, 'official_account_id') ??
        await _id(client, 'support_recipient_id');
  }

  static Future<String?> _id(SupabaseClient client, String name) async {
    try {
      final value = await client.rpc(name);
      if (value is String && value.isNotEmpty) return value;
    } catch (_) {}
    return null;
  }
}

class OfficialStoryRepository {
  OfficialStoryRepository._();

  static final _active = RecentValue<List<OfficialStory>>();
  static final _locallySeen = <String>{};
  static Timer? _expiry;

  static void forgetActive() => _active.forget();

  static void debugReset() {
    _locallySeen.clear();
    _expiry?.cancel();
    _expiry = null;
    _active.forget();
    debugLoad = null;
    debugSignedMedia = null;
    StoryRefresh.instance.cancelPending();
  }

  static Future<List<OfficialStory>> Function()? debugLoad;
  static Future<String?> Function(String? path)? debugSignedMedia;
  static const imageLimit = 8 * 1024 * 1024;
  static const videoLimit = 50 * 1024 * 1024;
  static const maxVideo = Duration(seconds: 60);

  static SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  static Future<List<OfficialStory>> active() async {
    final debug = debugLoad;
    if (debug != null) return _present(await debug());
    final stories = await _active.remember(_loadActive);
    _armExpiry(stories);
    return _present(stories);
  }

  /// One row per id. A view recorded on this device fills the ring immediately,
  /// before the next server read includes `official_story_views`.
  static List<OfficialStory> _present(List<OfficialStory> stories) {
    final ids = <String>{};
    final next = <OfficialStory>[];
    for (final story in stories) {
      if (!ids.add(story.id)) continue;
      next.add(
        !story.seen && _locallySeen.contains(story.id)
            ? story.copyWith(seen: true)
            : story,
      );
    }
    return next;
  }

  static void _armExpiry(List<OfficialStory> stories) {
    _expiry?.cancel();
    _expiry = null;
    if (debugLoad != null) return;
    DateTime? soonest;
    final now = DateTime.now();
    for (final story in stories) {
      final at = story.expiresAt;
      if (!at.isAfter(now)) continue;
      if (soonest == null || at.isBefore(soonest)) soonest = at;
    }
    if (soonest == null) return;
    final delay = soonest.difference(now) + const Duration(seconds: 1);
    _expiry = Timer(delay, () {
      _expiry = null;
      StoryRefresh.instance.ping();
    });
  }

  static Future<List<OfficialStory>> _loadActive() async {
    final client = _client;
    if (client == null) return const [];
    try {
      final rows = await client
          .from('official_stories')
          .select(
            'id, official_user_id, kind, body, media_path, created_at, expires_at',
          )
          .order('created_at');
      final stories = <OfficialStory>[];
      for (final row in rows) {
        final story = _parse(row);
        if (story != null) stories.add(story);
      }
      if (stories.isEmpty || client.auth.currentUser == null) return stories;
      final ids = stories.map((story) => story.id).toList();
      final liked = await _ids(client, 'official_story_likes', ids);
      final seen = await _ids(client, 'official_story_views', ids);
      final ready = [
        for (final story in stories)
          OfficialStory(
            id: story.id,
            officialUserId: story.officialUserId,
            kind: story.kind,
            createdAt: story.createdAt,
            expiresAt: story.expiresAt,
            body: story.body,
            mediaPath: story.mediaPath,
            liked: liked.contains(story.id),
            seen: seen.contains(story.id),
          ),
      ];
      return ready;
    } catch (_) {
      return const [];
    }
  }

  static Future<String?> signedMedia(String? path) async {
    final debug = debugSignedMedia;
    if (debug != null) return debug(path);
    final object = path?.trim() ?? '';
    if (object.isEmpty || !object.startsWith('stories/')) return null;
    final client = _client;
    if (client == null) return null;
    try {
      return await client.storage
          .from('official-stories')
          .createSignedUrl(object, 60 * 60)
          .timeout(const Duration(seconds: 12));
    } catch (_) {
      return null;
    }
  }

  static void markSeen(String id) {
    if (id.isEmpty || !_locallySeen.add(id)) return;
    StoryRefresh.instance.reveal();
  }

  static Future<void> recordView(String id) async {
    markSeen(id);
    final client = _client;
    if (client == null || client.auth.currentUser == null) return;
    try {
      await client.rpc(
        'record_official_story_view',
        params: {'p_story_id': id},
      );
    } catch (_) {}
  }

  static Future<void> setLiked({
    required String id,
    required bool liked,
  }) async {
    if (debugLoad != null) return;
    final client = _client;
    final user = client?.auth.currentUser?.id;
    if (client == null || user == null) {
      throw const StoryProblemException(StoryProblem.failed);
    }
    if (liked) {
      await client.from('official_story_likes').insert({'story_id': id});
    } else {
      await client
          .from('official_story_likes')
          .delete()
          .eq('story_id', id)
          .eq('user_id', user);
    }
  }

  static Future<int?> viewerCount(String id) async {
    final client = _client;
    if (client == null) return null;
    try {
      final value = await client.rpc(
        'official_story_viewer_count',
        params: {'p_story_id': id},
      );
      if (value is int) return value;
      if (value is num) return value.toInt();
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<int?> followerCount(String subjectId) async {
    final client = _client;
    if (client == null) return null;
    try {
      final value = await client.rpc(
        'official_follower_count',
        params: {'p_subject': subjectId},
      );
      if (value is int) return value;
      if (value is num) return value.toInt();
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> publish({
    required String kind,
    String body = '',
    String? filePath,
    String? mime,
  }) async {
    final client = _client;
    if (client == null) {
      throw const StoryProblemException(StoryProblem.failed);
    }
    final text = body.trim();
    final video = kind == 'video';
    String? object;
    int? durationMs;
    try {
      if (kind == 'text') {
        if (text.isEmpty || text.length > 500) {
          throw const StoryProblemException(StoryProblem.failed);
        }
      } else {
        final path = filePath?.trim() ?? '';
        final file = File(path);
        if (path.isEmpty || !await file.exists()) {
          throw const StoryProblemException(StoryProblem.failed);
        }
        final raw = await file.readAsBytes();
        final sniffed = sniffStoryMedia(raw);
        if (sniffed.unsupported || sniffed.isVideo != video) {
          throw const StoryProblemException(StoryProblem.unsupported);
        }
        final bytes = sniffed.transcodeToJpeg ? await _jpegStill(raw) : raw;
        if (bytes.length > (video ? videoLimit : imageLimit)) {
          throw const StoryProblemException(StoryProblem.tooLarge);
        }
        if (video) durationMs = await _durationMs(file);
        final delivery = sniffed.transcodeToJpeg ? 'image/jpeg' : sniffed.mime;
        object = _objectPath(delivery, video: video);
        await client.storage
            .from('official-stories')
            .uploadBinary(
              object,
              bytes,
              fileOptions: FileOptions(contentType: delivery, upsert: false),
            );
      }
      await _publish(
        client,
        kind: kind,
        body: text.isEmpty ? null : text,
        mediaPath: object,
        durationMs: durationMs,
      );
      StoryRefresh.instance.ping();
    } on StoryProblemException {
      await _remove(client, object);
      rethrow;
    } catch (error) {
      await _remove(client, object);
      final message = '$error';
      if (message.contains('official_account_missing')) {
        throw const StoryProblemException(StoryProblem.unavailable);
      }
      if (message.contains('invalid_image') || message.contains('mime')) {
        throw const StoryProblemException(StoryProblem.unsupported);
      }
      throw const StoryProblemException(StoryProblem.failed);
    }
  }

  static Future<void> delete(String id) async {
    final client = _client;
    if (client == null) {
      throw const StoryProblemException(StoryProblem.failed);
    }
    try {
      await client.rpc('delete_official_story', params: {'p_story_id': id});
      StoryRefresh.instance.ping();
    } catch (_) {
      throw const StoryProblemException(StoryProblem.failed);
    }
  }

  static Future<void> _publish(
    SupabaseClient client, {
    required String kind,
    required String? body,
    required String? mediaPath,
    required int? durationMs,
  }) async {
    final params = <String, Object?>{
      'p_kind': kind,
      'p_body': body,
      'p_media_path': mediaPath,
      'p_duration_ms': ?durationMs,
    };
    try {
      await client.rpc('publish_official_story', params: params);
    } on PostgrestException catch (error) {
      final missing =
          error.code == 'PGRST202' ||
          error.message.contains('Could not find the function');
      if (durationMs == null || !missing) rethrow;
      params.remove('p_duration_ms');
      await client.rpc('publish_official_story', params: params);
    }
  }

  static const _stills = MethodChannel('forsale/listing_images');

  /// JPEG delivery for a HEIC/HEIF still. The file on disk is not replaced.
  static Future<Uint8List> _jpegStill(Uint8List bytes) async {
    final raw = await _stills.invokeMethod<Object?>('previewJpeg', {
      'bytes': bytes,
      'maxEdge': 1600,
    });
    final Uint8List? jpeg = switch (raw) {
      Uint8List value => value,
      List<int> value => Uint8List.fromList(value),
      _ => null,
    };
    if (jpeg == null || !looksLikeJpeg(jpeg)) {
      throw const StoryProblemException(StoryProblem.unsupported);
    }
    return jpeg;
  }

  static Future<int> _durationMs(File file) async {
    final controller = VideoPlayerController.file(file);
    try {
      await controller.initialize();
      final duration = controller.value.duration;
      if (duration > maxVideo || duration <= Duration.zero) {
        throw const StoryProblemException(StoryProblem.tooLong);
      }
      return duration.inMilliseconds;
    } finally {
      await controller.dispose();
    }
  }

  static Future<void> _remove(SupabaseClient client, String? object) async {
    if (object == null) return;
    try {
      await client.storage.from('official-stories').remove([object]);
    } catch (_) {}
  }

  static String _objectPath(String mime, {required bool video}) {
    final extension = switch (mime) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      'video/quicktime' => 'mov',
      'video/mp4' => 'mp4',
      _ => video ? 'mp4' : 'jpg',
    };
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final salt = Random().nextInt(1 << 20);
    return 'stories/$stamp-$salt.$extension';
  }

  static Future<Set<String>> _ids(
    SupabaseClient client,
    String table,
    List<String> ids,
  ) async {
    try {
      final rows = await client
          .from(table)
          .select('story_id')
          .inFilter('story_id', ids);
      return {
        for (final row in rows)
          if (row['story_id'] is String) row['story_id'] as String,
      };
    } catch (_) {
      return const {};
    }
  }

  static OfficialStory? _parse(Map<String, dynamic> row) {
    final id = row['id'];
    final official = row['official_user_id'];
    final kind = row['kind'];
    if (id is! String || official is! String || kind is! String) return null;
    final created =
        DateTime.tryParse('${row['created_at']}')?.toLocal() ?? DateTime.now();
    final expires =
        DateTime.tryParse('${row['expires_at']}')?.toLocal() ?? created;
    return OfficialStory(
      id: id,
      officialUserId: official,
      kind: kind,
      body: row['body'] is String ? row['body'] as String : '',
      mediaPath: row['media_path'] is String
          ? row['media_path'] as String
          : null,
      createdAt: created,
      expiresAt: expires,
    );
  }
}
