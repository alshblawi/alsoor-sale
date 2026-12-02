import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../listings/domain/listing_input.dart';
import '../../listings/domain/listing_models.dart';

const listingImageChannel = MethodChannel('forsale/listing_images');

/// Maps a native picker failure onto the Add Ad field message.
///
/// Gallery success used to throw before the file was read: the iOS codec
/// returns `List<Object?>`, and `invokeMethod<List<dynamic>>` rejects that
/// cast. Restricted camera access and microphone denial do not contain
/// "denied", so they are matched separately.
ListingFieldIssue? mediaSelectionIssue(Object error, {bool video = false}) {
  logMediaFailure(error);
  if (error is PlatformException) {
    final code = error.code.toLowerCase();
    if (code.contains('denied') ||
        code.contains('restricted') ||
        code.contains('microphone')) {
      return ListingFieldIssue.permissionDenied;
    }
    if (code == 'multiple_request') return null;
  }
  return video
      ? ListingFieldIssue.videoUnavailable
      : ListingFieldIssue.imageUnavailable;
}

/// Waits for one frame after the picker closes.
///
/// The draft preview and video player must not be created while UIKit is
/// still dismissing the picker.
Future<void> settleAfterMediaPicker() {
  final binding = SchedulerBinding.instance;
  if (!binding.hasScheduledFrame) binding.scheduleFrame();
  return binding.endOfFrame;
}

void logMediaFailure(Object error) {
  if (!kDebugMode) return;
  if (error is PlatformException) {
    debugPrint(
      'forsale media: code=${error.code} message=${error.message} details=${error.details}',
    );
    return;
  }
  debugPrint('forsale media: $error');
}

/// Paths returned by the iOS runner. Accepts the codec's `List<Object?>`.
List<String> pathsFromChannel(Object? result) {
  if (result == null) return const [];
  if (result is! List) {
    throw PlatformException(
      code: 'invalid_result',
      message: 'Expected a list of file paths.',
      details: result.runtimeType.toString(),
    );
  }
  return [
    for (final item in result)
      if (item is String && item.isNotEmpty) item,
  ];
}

/// Gallery photos. On iOS the runner copies the concrete HEIC, JPEG, or PNG.
Future<List<XFile>> pickListingGallery({
  required ImagePicker picker,
  required int limit,
}) async {
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    try {
      final result = await listingImageChannel.invokeMethod<Object?>(
        'pickGallery',
        {'limit': limit},
      );
      return [for (final path in pathsFromChannel(result)) XFile(path)];
    } on MissingPluginException {
      logMediaFailure(MissingPluginException('forsale/listing_images'));
      return picker.pickMultiImage(limit: limit, requestFullMetadata: false);
    }
  }
  return picker.pickMultiImage(
    imageQuality: 85,
    maxWidth: 2048,
    limit: limit,
    requestFullMetadata: false,
  );
}

/// Camera photo. On iOS the runner encodes through UIImage drawing.
Future<XFile?> pickListingCamera({required ImagePicker picker}) async {
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    try {
      final path = await listingImageChannel.invokeMethod<Object?>(
        'pickCamera',
      );
      if (path == null) return null;
      if (path is! String || path.isEmpty) {
        throw PlatformException(
          code: 'invalid_result',
          message: 'Expected a photo path.',
          details: path.runtimeType.toString(),
        );
      }
      return XFile(path);
    } on MissingPluginException {
      logMediaFailure(MissingPluginException('forsale/listing_images'));
      return picker.pickImage(
        source: ImageSource.camera,
        requestFullMetadata: false,
      );
    }
  }
  return picker.pickImage(
    source: ImageSource.camera,
    imageQuality: 85,
    maxWidth: 2048,
    requestFullMetadata: false,
  );
}

/// Gallery or camera video. On iOS the runner copies the MP4 or MOV file.
Future<XFile?> pickListingVideo({
  required ImagePicker picker,
  required ImageSource source,
}) async {
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    try {
      final path = await listingImageChannel.invokeMethod<Object?>(
        source == ImageSource.camera ? 'pickCameraVideo' : 'pickGalleryVideo',
        {'maxDuration': ListingVideo.maxDurationSeconds.round()},
      );
      if (path == null) return null;
      if (path is! String || path.isEmpty) {
        throw PlatformException(
          code: 'invalid_result',
          message: 'Expected a video path.',
          details: path.runtimeType.toString(),
        );
      }
      return XFile(path);
    } on MissingPluginException {
      logMediaFailure(MissingPluginException('forsale/listing_images'));
    }
  }
  return picker.pickVideo(
    source: source,
    maxDuration: Duration(seconds: ListingVideo.maxDurationSeconds.round()),
  );
}
