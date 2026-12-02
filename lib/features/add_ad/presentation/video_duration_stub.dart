import 'package:video_player/video_player.dart';

/// Duration for Flutter web, where the file path is a blob or network URL.
Future<double?> videoDurationSeconds(String path) async {
  if (path.isEmpty) return null;
  final uri = Uri.tryParse(path);
  if (uri == null || !uri.hasScheme) return null;
  final controller = VideoPlayerController.networkUrl(uri);
  try {
    await controller.initialize();
    final milliseconds = controller.value.duration.inMilliseconds;
    if (milliseconds <= 0) return null;
    return milliseconds / 1000;
  } catch (_) {
    return null;
  } finally {
    await controller.dispose();
  }
}
