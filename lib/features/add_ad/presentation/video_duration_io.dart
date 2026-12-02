import 'dart:io';

import 'package:video_player/video_player.dart';

Future<double?> videoDurationSeconds(String path) async {
  if (path.isEmpty) return null;
  final controller = VideoPlayerController.file(File(path));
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
