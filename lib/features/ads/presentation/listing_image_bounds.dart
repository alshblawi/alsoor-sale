import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../data/public_listing.dart';
import 'heic_listing_image.dart';

/// Destination rectangle of [image] drawn with [BoxFit.contain] in [viewport].
///
/// The result is in the viewport's coordinate space. Letterboxing is the area
/// outside this rectangle. An unusable size returns [Rect.zero].
Rect containedImageRect({required Size image, required Size viewport}) {
  if (!_usable(image) || !_usable(viewport)) return Rect.zero;
  final fitted = applyBoxFit(BoxFit.contain, image, viewport);
  final destination = fitted.destination;
  if (destination.width <= 0 || destination.height <= 0) return Rect.zero;
  final dx = (viewport.width - destination.width) / 2;
  final dy = (viewport.height - destination.height) / 2;
  return Rect.fromLTWH(dx, dy, destination.width, destination.height);
}

bool _usable(Size size) {
  return size.width.isFinite &&
      size.height.isFinite &&
      size.width > 0 &&
      size.height > 0;
}

/// Resolves a listing photo's pixel size. Tests replace this.
///
/// The stored file is only read. HEIC is decoded through the existing
/// in-memory preview, whose aspect ratio matches the original.
Future<Size?> Function(String url) listingImageSize = resolveListingImageSize;

Future<Size?> resolveListingImageSize(String url) async {
  if (isHeicListingUrl(url)) {
    final bytes = await previewListingHeic(url);
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        final width = descriptor.width.toDouble();
        final height = descriptor.height.toDouble();
        if (width <= 0 || height <= 0) return null;
        return Size(width, height);
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }

  final completer = Completer<Size?>();
  final stream = NetworkImage(url).resolve(const ImageConfiguration());
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      if (completer.isCompleted) return;
      completer.complete(
        Size(info.image.width.toDouble(), info.image.height.toDouble()),
      );
    },
    onError: (Object _, StackTrace? _) {
      if (!completer.isCompleted) completer.complete(null);
    },
  );
  stream.addListener(listener);
  try {
    return await completer.future;
  } finally {
    stream.removeListener(listener);
  }
}
